"""Retrieval services for the Constitution corpus (BM25, Dense, and Hybrid RRF).

Provides:
1. **Exact article lookup** — recognizes explicit article references (e.g.
   ``43-modda``, ``modda 43``, ``article 43``, ``43-statya``).
2. **BM25 sparse retrieval** — tokenized, apostrophe-normalized full-text search
   across all 155 articles.
3. **Hybrid retrieval (BM25 + Dense + RRF)** — combines BM25 candidates and
   ChromaDB dense vector candidates using Reciprocal Rank Fusion:
   ``RRF_score(d) = sum_i 1 / (k + rank_i(d))``.
"""

from __future__ import annotations

import logging
import re
import unicodedata
from dataclasses import dataclass
from typing import TYPE_CHECKING, Sequence

from rank_bm25 import BM25Okapi

from app.services.constitution_loader import Article, ConstitutionData

if TYPE_CHECKING:
    from app.services.embedding_service import EmbeddingService
    from app.services.vector_store_service import ChromaVectorStore, VectorSearchHit

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Apostrophe / Unicode normalization helpers
# ---------------------------------------------------------------------------

# All known apostrophe-like characters used in Uzbek Latin text
_APOSTROPHE_CHARS = re.compile(r"[ʻʼ''`´ʹʾ\u02BB\u02BC\u2018\u2019\u0027\u0060]")

# Pattern to detect explicit article-number queries
_ARTICLE_NUM_RE = re.compile(
    r"""
    (?:^|\b)
    (?:
        (\d{1,4})\s*[-‐–—]?\s*modd[a-z]*   |   # "43-modda", "43 modda", "43-moddada"
        modd[a-z]*\s*[-‐–—]?\s*(\d{1,4})   |   # "modda 43"
        article\s*(\d{1,4})                |   # "article 43"
        (\d{1,4})\s*[-‐–—]?\s*stat[a-z]*   |   # "43-statya" (Russian)
        stat[a-z]*\s*[-‐–—]?\s*(\d{1,4})       # "statya 43"
    )
    (?:\b|$)
    """,
    re.IGNORECASE | re.VERBOSE,
)


def normalize_apostrophes(text: str) -> str:
    """Replace all apostrophe variants with a single ASCII apostrophe."""
    return _APOSTROPHE_CHARS.sub("'", text)


_STOPWORDS = frozenset({
    "va", "ham", "yoki", "bu", "u", "shu", "o'sha", "bilan", "uchun", "haqida",
    "qaysi", "nima", "kim", "qanday", "qancha", "qayerda", "necha", "nechta", "nechiga",
    "deyilgan", "belgilangan", "ko'rsatilgan", "berilgan", "mumkin", "kerak",
    "modda", "moddada", "moddalarda", "moddasi", "konstitutsiya", "konstitutsiyada",
    "konstitutsiyaning", "bo'yicha", "tarzda", "holda", "barcha", "har",
    "qilish", "etish", "bo'lish", "tartibi", "qonun",
})


def _tokenize(text: str) -> list[str]:
    """Lowercase, normalize apostrophes, filter stopwords, and add light Uzbek stems."""
    text = normalize_apostrophes(text.lower())
    text = unicodedata.normalize("NFC", text)
    words = re.findall(r"[a-zA-Zа-яА-ЯёЁ0-9']+", text)
    tokens: list[str] = []
    for word in words:
        if word in _STOPWORDS or len(word) <= 1:
            continue
        tokens.append(word)
        if len(word) >= 6:
            tokens.append(word[:4])
            tokens.append(word[:5])
    return tokens


def _extract_raw_article_numbers(query: str) -> list[int]:
    """Extract all explicit article numbers mentioned in the query (even out-of-range)."""
    numbers: list[int] = []
    for m in _ARTICLE_NUM_RE.finditer(normalize_apostrophes(query.lower())):
        for g in m.groups():
            if g is not None:
                numbers.append(int(g))
    return numbers


def _extract_article_numbers(query: str) -> list[int]:
    """Extract valid Constitution article numbers (1..155) mentioned in the query."""
    return [n for n in _extract_raw_article_numbers(query) if 1 <= n <= 155]


# ---------------------------------------------------------------------------
# Retrieval result
# ---------------------------------------------------------------------------

@dataclass(frozen=True, slots=True)
class RetrievalResult:
    """A single retrieved article with relevance score and optional rank metadata."""

    article: Article
    score: float          # 0.0 – 1.0 normalized relevance
    strategy: str         # 'exact' | 'bm25' | 'dense' | 'hybrid'
    rrf_score: float = 0.0
    bm25_rank: int | None = None
    dense_rank: int | None = None
    bm25_score: float | None = None
    dense_score: float | None = None


# ---------------------------------------------------------------------------
# BM25 Retrieval index (built once at startup)
# ---------------------------------------------------------------------------

class RetrievalIndex:
    """In-memory BM25 index over the Constitution corpus."""

    def __init__(self, constitution: ConstitutionData) -> None:
        self._constitution = constitution
        self._articles: list[Article] = list(constitution.articles)
        corpus: list[list[str]] = []
        for art in self._articles:
            combined = " ".join(
                filter(
                    None,
                    [
                        art.original_heading,
                        art.text,
                        art.section_title,
                        art.chapter_title or "",
                    ],
                )
            )
            corpus.append(_tokenize(combined))
        self._bm25 = BM25Okapi(corpus)
        logger.info("BM25 index built over %d articles", len(self._articles))

    @property
    def constitution(self) -> ConstitutionData:
        return self._constitution

    def search_bm25(
        self,
        query: str,
        top_k: int = 10,
        relevance_threshold: float = 0.0,
    ) -> list[RetrievalResult]:
        """Run BM25-only search without exact-article short-circuiting."""
        query_tokens = _tokenize(query)
        if not query_tokens:
            return []

        raw_scores = self._bm25.get_scores(query_tokens)
        scored = sorted(enumerate(raw_scores), key=lambda x: x[1], reverse=True)

        results: list[RetrievalResult] = []
        for idx, raw_score in scored:
            if raw_score <= 0:
                break
            normalized = round(float(raw_score) / (float(raw_score) + 12.0), 4)
            if normalized < relevance_threshold:
                continue
            art = self._articles[idx]
            results.append(
                RetrievalResult(
                    article=art,
                    score=normalized,
                    strategy="bm25",
                    bm25_score=normalized,
                )
            )
            if len(results) >= top_k:
                break

        return results

    def search(
        self,
        query: str,
        top_k: int = 5,
        relevance_threshold: float = 0.0,
    ) -> list[RetrievalResult]:
        """Return the top-K most relevant articles for *query* using exact lookup + BM25."""
        raw_numbers = _extract_raw_article_numbers(query)
        if raw_numbers:
            exact_results: dict[str, RetrievalResult] = {}
            for num in raw_numbers:
                art = self._constitution.article_by_number(num)
                if art and art.id not in exact_results:
                    exact_results[art.id] = RetrievalResult(
                        article=art, score=1.0, strategy="exact"
                    )
            if exact_results:
                return list(exact_results.values())[:top_k]
            # Explicit nonexistent article number (e.g. 200-modda)
            return []

        return self.search_bm25(
            query=query,
            top_k=top_k,
            relevance_threshold=relevance_threshold,
        )


# ---------------------------------------------------------------------------
# Reciprocal Rank Fusion (RRF) & Hybrid Retrieval
# ---------------------------------------------------------------------------

def reciprocal_rank_fusion(
    bm25_results: Sequence[RetrievalResult],
    dense_results: Sequence[RetrievalResult],
    rrf_k: int = 60,
    top_k: int = 5,
) -> list[RetrievalResult]:
    """Merge BM25 and dense results using Reciprocal Rank Fusion.

    ``RRF_score(d) = sum_i 1 / (rrf_k + rank_i(d))`` where ``rank_i(d)`` is 1-based.
    Normalizes ``score`` to ``[0.0, 1.0]`` against the theoretical two-list maximum
    ``2 / (rrf_k + 1)`` so downstream schemas and confidence scores remain in ``[0, 1]``.
    """
    if rrf_k < 0:
        raise ValueError("rrf_k must be non-negative.")

    by_id: dict[str, dict[str, object]] = {}

    for rank, item in enumerate(bm25_results, start=1):
        art_id = item.article.id
        entry = by_id.setdefault(
            art_id,
            {
                "article": item.article,
                "rrf_score": 0.0,
                "bm25_rank": None,
                "dense_rank": None,
                "bm25_score": None,
                "dense_score": None,
            },
        )
        entry["rrf_score"] = float(entry["rrf_score"]) + (1.0 / (rrf_k + rank))
        entry["bm25_rank"] = rank
        entry["bm25_score"] = item.score

    for rank, item in enumerate(dense_results, start=1):
        art_id = item.article.id
        entry = by_id.setdefault(
            art_id,
            {
                "article": item.article,
                "rrf_score": 0.0,
                "bm25_rank": None,
                "dense_rank": None,
                "bm25_score": None,
                "dense_score": None,
            },
        )
        entry["rrf_score"] = float(entry["rrf_score"]) + (1.0 / (rrf_k + rank))
        entry["dense_rank"] = rank
        entry["dense_score"] = item.score

    max_possible_rrf = 2.0 / (rrf_k + 1)
    fused: list[RetrievalResult] = []
    for entry in by_id.values():
        raw_rrf = float(entry["rrf_score"])
        norm_score = min(1.0, round(raw_rrf / max_possible_rrf, 4))
        fused.append(
            RetrievalResult(
                article=entry["article"],  # type: ignore[arg-type]
                score=norm_score,
                strategy="hybrid",
                rrf_score=round(raw_rrf, 6),
                bm25_rank=entry["bm25_rank"],  # type: ignore[arg-type]
                dense_rank=entry["dense_rank"],  # type: ignore[arg-type]
                bm25_score=entry["bm25_score"],  # type: ignore[arg-type]
                dense_score=entry["dense_score"],  # type: ignore[arg-type]
            )
        )

    fused.sort(
        key=lambda r: (
            r.rrf_score,
            r.dense_score or 0.0,
            r.bm25_score or 0.0,
        ),
        reverse=True,
    )
    return fused[:top_k]


class HybridRetrievalService:
    """Hybrid retrieval combining exact lookup, BM25 sparse search, and ChromaDB dense search via RRF."""

    def __init__(
        self,
        bm25_index: RetrievalIndex,
        embedding_service: EmbeddingService,
        vector_store: ChromaVectorStore,
        bm25_top_k: int = 5,
        dense_top_k: int = 5,
        rrf_k: int = 60,
        dense_min_similarity: float = 0.62,
    ) -> None:
        self._bm25 = bm25_index
        self._embedding = embedding_service
        self._vector_store = vector_store
        self._bm25_top_k = bm25_top_k
        self._dense_top_k = dense_top_k
        self._rrf_k = rrf_k
        self._dense_min_similarity = dense_min_similarity

    @property
    def constitution(self) -> ConstitutionData:
        return self._bm25.constitution

    def search_dense(
        self,
        query: str,
        top_k: int | None = None,
        min_similarity: float | None = None,
    ) -> list[RetrievalResult]:
        """Run dense-only semantic search via Gemini embeddings + ChromaDB."""
        effective_k = top_k if top_k is not None else self._dense_top_k
        threshold = (
            min_similarity if min_similarity is not None else self._dense_min_similarity
        )

        query_vec = self._embedding.embed_query(query)
        hits: list[VectorSearchHit] = self._vector_store.query(
            query_embedding=query_vec,
            top_k=effective_k,
        )

        results: list[RetrievalResult] = []
        for hit in hits:
            if hit.similarity < threshold:
                continue
            art = self.constitution.article_by_number(hit.article_number)
            if art is None:
                logger.warning(
                    "Vector store returned unknown article_number=%d; skipping",
                    hit.article_number,
                )
                continue
            results.append(
                RetrievalResult(
                    article=art,
                    score=round(hit.similarity, 4),
                    strategy="dense",
                    dense_score=round(hit.similarity, 4),
                )
            )
        return results

    def search(
        self,
        query: str,
        top_k: int = 5,
        relevance_threshold: float = 0.0,
    ) -> list[RetrievalResult]:
        """Return top-K articles using exact lookup or BM25 + Dense + RRF."""
        # 1. Exact article lookup (preserves existing behavior)
        raw_numbers = _extract_raw_article_numbers(query)
        if raw_numbers:
            exact_results: dict[str, RetrievalResult] = {}
            for num in raw_numbers:
                art = self.constitution.article_by_number(num)
                if art and art.id not in exact_results:
                    exact_results[art.id] = RetrievalResult(
                        article=art, score=1.0, strategy="exact"
                    )
            if exact_results:
                return list(exact_results.values())[:top_k]
            return []

        # 2. BM25 sparse candidates
        bm25_candidates = self._bm25.search_bm25(
            query=query,
            top_k=self._bm25_top_k,
            relevance_threshold=relevance_threshold,
        )

        # 3. Dense vector candidates (explicit failure if embedding or ChromaDB fails)
        dense_candidates = self.search_dense(
            query=query,
            top_k=self._dense_top_k,
            min_similarity=self._dense_min_similarity,
        )

        if not bm25_candidates and not dense_candidates:
            return []

        # 4. Reciprocal Rank Fusion
        return reciprocal_rank_fusion(
            bm25_results=bm25_candidates,
            dense_results=dense_candidates,
            rrf_k=self._rrf_k,
            top_k=top_k,
        )
