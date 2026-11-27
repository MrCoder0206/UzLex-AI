"""Persistent ChromaDB vector storage service for Constitution articles.

Stores one record per article with stable IDs (``article_<number>``),
metadata (``article_number``, ``article_id``, ``title``, ``chapter``, ``section``,
``content_hash``), document text, and normalized embeddings.

Uses content hashing so unchanged articles are never re-embedded on restart.
"""

from __future__ import annotations

import hashlib
import logging
from dataclasses import dataclass
from pathlib import Path
from typing import TYPE_CHECKING, Sequence

import chromadb
from chromadb.config import Settings as ChromaSettings

from app.core.exceptions import VectorStoreError
from app.services.embedding_service import EmbeddingService, format_article_for_embedding

if TYPE_CHECKING:
    from app.services.constitution_loader import Article, ConstitutionData

logger = logging.getLogger(__name__)

_BACKEND_ROOT = Path(__file__).resolve().parents[2]


def resolve_persist_dir(persist_dir: str | Path) -> Path:
    """Resolve relative persistence paths against the backend root directory."""
    path = Path(persist_dir)
    if path.is_absolute():
        return path
    return (_BACKEND_ROOT / path).resolve()


def stable_article_record_id(article_number: int) -> str:
    """Return stable ChromaDB record ID, e.g. ``article_27``."""
    return f"article_{article_number}"


def compute_article_hash(
    document_text: str,
    model_name: str,
    dimensions: int,
) -> str:
    """Compute a deterministic SHA-256 hash over content and embedding config."""
    payload = f"{model_name}:{dimensions}\n{document_text}".encode("utf-8")
    return hashlib.sha256(payload).hexdigest()


@dataclass(frozen=True, slots=True)
class VectorSearchHit:
    """Single dense vector search hit from ChromaDB."""

    record_id: str
    article_number: int
    article_id: str
    similarity: float  # cosine similarity in [0.0, 1.0]


@dataclass(frozen=True, slots=True)
class IndexSyncStats:
    """Summary of an indexing / synchronization run."""

    total_articles: int
    reused_count: int
    embedded_count: int
    deleted_count: int
    rebuilt: bool


class ChromaVectorStore:
    """Persistent ChromaDB store for Constitution article embeddings."""

    def __init__(
        self,
        persist_dir: str | Path = "data/chroma",
        collection_name: str = "constitution_articles",
        expected_dimensions: int = 768,
        client: chromadb.ClientAPI | None = None,
    ) -> None:
        self._persist_path = resolve_persist_dir(persist_dir)
        self._collection_name = collection_name
        self._expected_dimensions = expected_dimensions

        try:
            if client is None:
                self._persist_path.mkdir(parents=True, exist_ok=True)
                self._client = chromadb.PersistentClient(
                    path=str(self._persist_path),
                    settings=ChromaSettings(anonymized_telemetry=False),
                )
            else:
                self._client = client

            self._collection = self._client.get_or_create_collection(
                name=self._collection_name,
                metadata={"hnsw:space": "cosine"},
            )
        except Exception as exc:
            logger.exception("Failed to initialize ChromaDB at %s", self._persist_path)
            raise VectorStoreError(
                f"Failed to initialize vector database: {type(exc).__name__}"
            ) from exc

        logger.info(
            "ChromaVectorStore ready: path=%s collection=%s count=%d",
            self._persist_path,
            self._collection_name,
            self.count(),
        )

    @property
    def persist_path(self) -> Path:
        return self._persist_path

    @property
    def collection_name(self) -> str:
        return self._collection_name

    @property
    def expected_dimensions(self) -> int:
        return self._expected_dimensions

    def count(self) -> int:
        """Return total number of stored records in the collection."""
        try:
            return int(self._collection.count())
        except Exception as exc:
            raise VectorStoreError(
                f"Failed to read vector database count: {type(exc).__name__}"
            ) from exc

    def validate_dimensions(self) -> None:
        """Verify stored embeddings match ``expected_dimensions``."""
        try:
            existing = self._collection.get(limit=5, include=["embeddings"])
        except Exception as exc:
            raise VectorStoreError(
                f"Failed to validate vector dimensions: {type(exc).__name__}"
            ) from exc

        embeddings = existing.get("embeddings")
        if embeddings is None or len(embeddings) == 0:
            return

        for idx, vec in enumerate(embeddings):
            if len(vec) != self._expected_dimensions:
                raise VectorStoreError(
                    f"Stored embedding dimension mismatch at record {idx}: "
                    f"expected {self._expected_dimensions}, got {len(vec)}."
                )

    def sync_constitution(
        self,
        constitution: ConstitutionData,
        embedding_service: EmbeddingService,
        force_rebuild: bool = False,
        batch_size: int = 50,
        max_rate_limit_retries: int = 2,
        retry_base_delay: float = 2.0,
    ) -> IndexSyncStats:
        """Ensure all Constitution articles are indexed, embedding only new/changed ones."""
        if embedding_service.dimensions != self._expected_dimensions:
            raise VectorStoreError(
                f"Embedding service dimensions ({embedding_service.dimensions}) do not match "
                f"vector store expected dimensions ({self._expected_dimensions})."
            )

        if force_rebuild:
            logger.info("Rebuilding ChromaDB collection '%s'", self._collection_name)
            try:
                self._client.delete_collection(self._collection_name)
                self._collection = self._client.get_or_create_collection(
                    name=self._collection_name,
                    metadata={"hnsw:space": "cosine"},
                )
            except Exception as exc:
                raise VectorStoreError(
                    f"Failed to rebuild vector collection: {type(exc).__name__}"
                ) from exc

        try:
            existing = self._collection.get(include=["metadatas"])
        except Exception as exc:
            raise VectorStoreError(
                f"Failed to inspect existing vector records: {type(exc).__name__}"
            ) from exc

        existing_ids = list(existing.get("ids") or [])
        existing_metas = list(existing.get("metadatas") or [])
        existing_hashes: dict[str, str] = {}
        for rec_id, meta in zip(existing_ids, existing_metas):
            if isinstance(meta, dict) and isinstance(meta.get("content_hash"), str):
                existing_hashes[rec_id] = meta["content_hash"]

        # Validate dimensions of existing records if any exist
        if existing_ids and not force_rebuild:
            try:
                self.validate_dimensions()
            except VectorStoreError:
                logger.warning(
                    "Existing vector dimensions mismatch expected %d; forcing re-embed.",
                    self._expected_dimensions,
                )
                existing_hashes.clear()

        to_embed_articles: list[Article] = []
        to_embed_docs: list[str] = []
        to_embed_hashes: list[str] = []
        desired_ids: set[str] = set()
        reused_count = 0

        for art in constitution.articles:
            rec_id = stable_article_record_id(art.number)
            desired_ids.add(rec_id)
            doc_text = format_article_for_embedding(art)
            content_hash = compute_article_hash(
                doc_text,
                model_name=embedding_service.model_name,
                dimensions=embedding_service.dimensions,
            )
            if existing_hashes.get(rec_id) == content_hash:
                reused_count += 1
            else:
                to_embed_articles.append(art)
                to_embed_docs.append(doc_text)
                to_embed_hashes.append(content_hash)

        # Remove any stale IDs not in the current Constitution corpus
        stale_ids = [rec_id for rec_id in existing_ids if rec_id not in desired_ids]
        if stale_ids:
            try:
                self._collection.delete(ids=stale_ids)
            except Exception as exc:
                raise VectorStoreError(
                    f"Failed to delete stale vector records: {type(exc).__name__}"
                ) from exc

        if to_embed_articles:
            logger.info(
                "Generating embeddings for %d Constitution articles (reusing %d unchanged)",
                len(to_embed_articles),
                reused_count,
            )
            step = max(1, batch_size)
            for start in range(0, len(to_embed_articles), step):
                art_batch = to_embed_articles[start : start + step]
                doc_batch = to_embed_docs[start : start + step]
                hash_batch = to_embed_hashes[start : start + step]
                vectors = embedding_service.embed_documents(
                    doc_batch,
                    max_rate_limit_retries=max_rate_limit_retries,
                    retry_base_delay=retry_base_delay,
                )
                self._upsert_records(
                    articles=art_batch,
                    documents=doc_batch,
                    embeddings=vectors,
                    content_hashes=hash_batch,
                )
        else:
            logger.info(
                "All %d Constitution article embeddings are up to date; 0 API calls needed.",
                reused_count,
            )

        return IndexSyncStats(
            total_articles=len(constitution.articles),
            reused_count=reused_count,
            embedded_count=len(to_embed_articles),
            deleted_count=len(stale_ids),
            rebuilt=force_rebuild,
        )

    def _upsert_records(
        self,
        articles: Sequence[Article],
        documents: Sequence[str],
        embeddings: Sequence[list[float]],
        content_hashes: Sequence[str],
    ) -> None:
        ids: list[str] = []
        metadatas: list[dict[str, str | int]] = []

        for art, vec, content_hash in zip(articles, embeddings, content_hashes):
            if len(vec) != self._expected_dimensions:
                raise VectorStoreError(
                    f"Cannot store vector for article {art.number}: "
                    f"expected {self._expected_dimensions} dims, got {len(vec)}."
                )
            ids.append(stable_article_record_id(art.number))
            metadatas.append(
                {
                    "article_number": int(art.number),
                    "article_id": art.id,
                    "title": art.original_heading,
                    "chapter": art.chapter_title or "",
                    "section": art.section_title,
                    "content_hash": content_hash,
                }
            )

        try:
            self._collection.upsert(
                ids=ids,
                documents=list(documents),
                embeddings=list(embeddings),
                metadatas=metadatas,
            )
        except Exception as exc:
            raise VectorStoreError(
                f"Failed to upsert vectors into ChromaDB: {type(exc).__name__}"
            ) from exc

    def query(
        self,
        query_embedding: Sequence[float],
        top_k: int = 10,
    ) -> list[VectorSearchHit]:
        """Search ChromaDB for the top-K most similar articles."""
        if len(query_embedding) != self._expected_dimensions:
            raise VectorStoreError(
                f"Query embedding dimension mismatch: expected {self._expected_dimensions}, "
                f"got {len(query_embedding)}."
            )

        total = self.count()
        if total == 0:
            raise VectorStoreError(
                "Vector database is empty. Run indexing before querying."
            )

        effective_k = min(max(1, top_k), total)
        try:
            raw = self._collection.query(
                query_embeddings=[list(query_embedding)],
                n_results=effective_k,
                include=["metadatas", "distances"],
            )
        except Exception as exc:
            raise VectorStoreError(
                f"Vector database query failed: {type(exc).__name__}"
            ) from exc

        ids_list = (raw.get("ids") or [[]])[0]
        metas_list = (raw.get("metadatas") or [[]])[0]
        distances_list = (raw.get("distances") or [[]])[0]

        hits: list[VectorSearchHit] = []
        for rec_id, meta, dist in zip(ids_list, metas_list, distances_list):
            if not isinstance(meta, dict):
                continue
            art_num = int(meta["article_number"])
            art_id = str(meta.get("article_id") or f"article-{art_num:03d}")
            # Cosine distance in ChromaDB is 1 - cosine_similarity
            similarity = max(0.0, min(1.0, 1.0 - float(dist)))
            hits.append(
                VectorSearchHit(
                    record_id=str(rec_id),
                    article_number=art_num,
                    article_id=art_id,
                    similarity=round(similarity, 6),
                )
            )

        hits.sort(key=lambda h: h.similarity, reverse=True)
        return hits
