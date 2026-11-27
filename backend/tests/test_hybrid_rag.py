"""Unit and integration tests for Hybrid RAG 2.0 (Embeddings, ChromaDB, RRF, HybridRetrieval)."""

from __future__ import annotations

import math
import os
from dataclasses import replace
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock

import httpx
import pytest
from google.genai import errors as genai_errors

from app.core.config import get_settings
from app.core.exceptions import (
    ConfigurationError,
    ExternalServiceError,
    RateLimitError,
    ServiceTimeoutError,
    VectorStoreError,
)
from app.services.constitution_loader import Article, ConstitutionData, load_constitution
from app.services.embedding_service import (
    EmbeddingService,
    format_article_for_embedding,
    l2_normalize,
)
from app.services.retrieval_service import (
    HybridRetrievalService,
    RetrievalIndex,
    RetrievalResult,
    reciprocal_rank_fusion,
)
from app.services.vector_store_service import ChromaVectorStore, stable_article_record_id


def _make_deterministic_vector(seed: int, dim: int = 8) -> list[float]:
    raw = [math.sin(seed * (i + 1) * 0.7) + 1.5 for i in range(dim)]
    return l2_normalize(raw)


def _make_mini_constitution() -> ConstitutionData:
    articles = [
        Article(
            id="article-025",
            number=25,
            original_heading="25-modda.",
            text="Yashash huquqi har bir insonning ajralmas huquqidir va u qonun bilan muhofaza qilinadi.",
            section_id="sec-2",
            section_number="II",
            section_title="INSON VA FUQARONING ASOSIY HUQUQLARI",
            chapter_id="ch-7",
            chapter_number="VII",
            chapter_title="Shaxsiy huquq va erkinliklar",
            source_start_line=1,
            source_end_line=5,
        ),
        Article(
            id="article-027",
            number=27,
            original_heading="27-modda.",
            text="Har kim erkinlik va shaxsiy daxlsizlik huquqiga ega. Shaxs sud qarorisiz 48 soatdan ortiq ushlab turilishi mumkin emas.",
            section_id="sec-2",
            section_number="II",
            section_title="INSON VA FUQARONING ASOSIY HUQUQLARI",
            chapter_id="ch-7",
            chapter_number="VII",
            chapter_title="Shaxsiy huquq va erkinliklar",
            source_start_line=6,
            source_end_line=10,
        ),
        Article(
            id="article-050",
            number=50,
            original_heading="50-modda.",
            text="Har kim ta'lim olish huquqiga ega. Davlat bepul umumiy o'rta ta'lim olishni kafolatlaydi.",
            section_id="sec-2",
            section_number="II",
            section_title="INSON VA FUQARONING ASOSIY HUQUQLARI",
            chapter_id="ch-9",
            chapter_number="IX",
            chapter_title="Iqtisodiy, ijtimoiy huquqlar",
            source_start_line=11,
            source_end_line=15,
        ),
    ]
    data = ConstitutionData(title="Konstitutsiya", language="uz", articles=articles)
    data._by_id = {a.id: a for a in articles}
    data._by_number = {a.number: a for a in articles}
    return data


# ---------------------------------------------------------------------------
# Phase 1: EmbeddingService unit tests (mocked Gemini SDK)
# ---------------------------------------------------------------------------

def test_embedding_service_requires_api_key() -> None:
    with pytest.raises(ConfigurationError):
        EmbeddingService(api_key="", model_name="gemini-embedding-001")


def test_embedding_service_document_query_and_normalization() -> None:
    mock_client = MagicMock()
    mock_client.models.embed_content.return_value = SimpleNamespace(
        embeddings=[SimpleNamespace(values=[3.0, 4.0, 0.0, 0.0])]
    )
    service = EmbeddingService(
        api_key="dummy",
        model_name="gemini-embedding-001",
        dimensions=4,
        normalize=True,
        client=mock_client,
    )

    doc_vec = service.embed_document("25-modda matni", title="25-modda.")
    assert len(doc_vec) == 4
    assert math.isclose(math.sqrt(sum(x * x for x in doc_vec)), 1.0, rel_tol=1e-6)
    assert math.isclose(doc_vec[0], 0.6, rel_tol=1e-6)
    assert math.isclose(doc_vec[1], 0.8, rel_tol=1e-6)

    q_vec = service.embed_query("Yashash huquqi")
    assert len(q_vec) == 4
    assert mock_client.models.embed_content.call_count == 2


def test_embedding_service_batch_and_dimension_validation() -> None:
    mock_client = MagicMock()
    mock_client.models.embed_content.side_effect = [
        SimpleNamespace(
            embeddings=[
                SimpleNamespace(values=[1.0, 0.0, 0.0, 0.0]),
                SimpleNamespace(values=[0.0, 1.0, 0.0, 0.0]),
            ]
        ),
        SimpleNamespace(
            embeddings=[
                SimpleNamespace(values=[0.0, 0.0, 1.0, 0.0]),
            ]
        ),
    ]
    service = EmbeddingService(
        api_key="dummy",
        dimensions=4,
        batch_size=2,
        client=mock_client,
    )

    vectors = service.embed_documents(["doc 1", "doc 2", "doc 3"])
    assert len(vectors) == 3
    assert mock_client.models.embed_content.call_count == 2

    # Wrong dimension returned by API
    mock_client.models.embed_content.side_effect = None
    mock_client.models.embed_content.return_value = SimpleNamespace(
        embeddings=[SimpleNamespace(values=[1.0, 2.0])]
    )
    with pytest.raises(ExternalServiceError):
        service.embed_query("test")


def test_embedding_service_error_mapping() -> None:
    mock_client = MagicMock()
    service = EmbeddingService(api_key="dummy", dimensions=4, client=mock_client)

    mock_client.models.embed_content.side_effect = httpx.ReadTimeout("timeout")
    with pytest.raises(ServiceTimeoutError):
        service.embed_query("test")

    mock_client.models.embed_content.side_effect = genai_errors.APIError(
        429, {"error": {"message": "quota"}}, None
    )
    with pytest.raises(RateLimitError):
        service.embed_query("test")

    mock_client.models.embed_content.side_effect = genai_errors.APIError(
        401, {"error": {"message": "bad key"}}, None
    )
    with pytest.raises(ConfigurationError):
        service.embed_query("test")


# ---------------------------------------------------------------------------
# Phase 2: ChromaVectorStore persistence, deduplication & change detection
# ---------------------------------------------------------------------------

def test_vector_store_persistence_dedup_and_change_detection(tmp_path: Path) -> None:
    data = _make_mini_constitution()
    dim = 8

    mock_emb = MagicMock(spec=EmbeddingService)
    mock_emb.model_name = "gemini-embedding-001"
    mock_emb.dimensions = dim
    mock_emb.embed_documents.side_effect = lambda texts, **_: [
        _make_deterministic_vector(i + 1, dim=dim) for i in range(len(texts))
    ]

    persist_dir = tmp_path / "chroma_db"
    store1 = ChromaVectorStore(
        persist_dir=persist_dir,
        collection_name="test_articles",
        expected_dimensions=dim,
    )

    # 1. Initial sync embeds all 3 articles
    stats1 = store1.sync_constitution(data, mock_emb)
    assert stats1.total_articles == 3
    assert stats1.embedded_count == 3
    assert stats1.reused_count == 0
    assert store1.count() == 3

    # 2. Re-open persistent store -> unchanged content reuses all embeddings (0 API calls)
    mock_emb.embed_documents.reset_mock()
    store2 = ChromaVectorStore(
        persist_dir=persist_dir,
        collection_name="test_articles",
        expected_dimensions=dim,
    )
    assert store2.count() == 3
    stats2 = store2.sync_constitution(data, mock_emb)
    assert stats2.reused_count == 3
    assert stats2.embedded_count == 0
    assert store2.count() == 3
    mock_emb.embed_documents.assert_not_called()

    # 3. Modify 1 article -> only that 1 article is re-embedded
    modified_articles = list(data.articles)
    modified_articles[0] = replace(
        modified_articles[0],
        text="Yangilangan yashash huquqi matni.",
    )
    modified_data = ConstitutionData(
        title=data.title,
        language=data.language,
        articles=modified_articles,
    )
    stats3 = store2.sync_constitution(modified_data, mock_emb)
    assert stats3.embedded_count == 1
    assert stats3.reused_count == 2
    assert store2.count() == 3
    mock_emb.embed_documents.assert_called_once()

    # 4. Query returns stable record ID and metadata
    q_vec = _make_deterministic_vector(1, dim=dim)
    hits = store2.query(q_vec, top_k=2)
    assert len(hits) == 2
    assert hits[0].record_id == stable_article_record_id(hits[0].article_number)


def test_vector_store_empty_query_and_dimension_mismatch_raise(tmp_path: Path) -> None:
    store = ChromaVectorStore(
        persist_dir=tmp_path / "empty_chroma",
        collection_name="empty_test",
        expected_dimensions=8,
    )
    with pytest.raises(VectorStoreError):
        store.query([0.1] * 8, top_k=3)

    with pytest.raises(VectorStoreError):
        store.query([0.1] * 4, top_k=3)


# ---------------------------------------------------------------------------
# Phase 3: RRF and HybridRetrievalService unit tests
# ---------------------------------------------------------------------------

def test_reciprocal_rank_fusion_merges_and_deduplicates() -> None:
    data = _make_mini_constitution()
    art25 = data.article_by_number(25)
    art27 = data.article_by_number(27)
    art50 = data.article_by_number(50)
    assert art25 and art27 and art50

    bm25_res = [
        RetrievalResult(article=art27, score=0.8, strategy="bm25"),
        RetrievalResult(article=art25, score=0.6, strategy="bm25"),
    ]
    dense_res = [
        RetrievalResult(article=art25, score=0.9, strategy="dense"),
        RetrievalResult(article=art50, score=0.75, strategy="dense"),
    ]

    fused = reciprocal_rank_fusion(bm25_res, dense_res, rrf_k=60, top_k=5)
    assert len(fused) == 3  # deduplicated
    # art25 appears in both (rank 2 in BM25, rank 1 in Dense) -> highest RRF score
    assert fused[0].article.number == 25
    assert fused[0].strategy == "hybrid"
    assert fused[0].bm25_rank == 2
    assert fused[0].dense_rank == 1
    expected_rrf_25 = round(1.0 / (60 + 2) + 1.0 / (60 + 1), 6)
    assert math.isclose(fused[0].rrf_score, expected_rrf_25, rel_tol=1e-6)
    assert [r.score for r in fused] == sorted([r.score for r in fused], reverse=True)


def test_hybrid_retrieval_exact_nonexistent_and_failure_propagation(tmp_path: Path) -> None:
    data = _make_mini_constitution()
    bm25 = RetrievalIndex(data)
    dim = 8

    mock_emb = MagicMock(spec=EmbeddingService)
    mock_emb.model_name = "gemini-embedding-001"
    mock_emb.dimensions = dim
    mock_emb.embed_documents.return_value = [
        _make_deterministic_vector(1, dim=dim),
        _make_deterministic_vector(2, dim=dim),
        _make_deterministic_vector(3, dim=dim),
    ]

    store = ChromaVectorStore(
        persist_dir=tmp_path / "hybrid_chroma",
        collection_name="hybrid_test",
        expected_dimensions=dim,
    )
    store.sync_constitution(data, mock_emb)

    hybrid = HybridRetrievalService(
        bm25_index=bm25,
        embedding_service=mock_emb,
        vector_store=store,
        bm25_top_k=5,
        dense_top_k=5,
        rrf_k=60,
        dense_min_similarity=0.0,
    )

    # 1. Exact article lookup returns only exact article without calling embedding API
    mock_emb.embed_query.reset_mock()
    exact = hybrid.search("27-modda nima deydi?", top_k=5)
    assert len(exact) == 1
    assert exact[0].article.number == 27
    assert exact[0].strategy == "exact"
    mock_emb.embed_query.assert_not_called()

    # 2. Nonexistent article returns empty without calling embedding API
    nonex = hybrid.search("200-modda haqida", top_k=5)
    assert nonex == []
    mock_emb.embed_query.assert_not_called()

    # 3. Normal semantic query calls embed_query and fuses BM25 + Dense
    mock_emb.embed_query.return_value = _make_deterministic_vector(1, dim=dim)
    res = hybrid.search("Hayotni himoya qilish", top_k=3)
    assert res
    assert res[0].strategy == "hybrid"
    mock_emb.embed_query.assert_called_once()

    # 4. Embedding API failure propagates explicitly (no silent BM25 fallback)
    mock_emb.embed_query.side_effect = RateLimitError("quota exceeded")
    with pytest.raises(RateLimitError):
        hybrid.search("Yashash huquqi", top_k=3)


# ---------------------------------------------------------------------------
# Real API + Local ChromaDB Integration Test (skipped if no API key or index)
# ---------------------------------------------------------------------------

def test_real_hybrid_retrieval_integration() -> None:
    """Integration test against real local ChromaDB and real Gemini Embedding API."""
    settings = get_settings()
    if not settings.gemini_api_key or os.getenv("RUN_REAL_API_TESTS", "1") != "1":
        pytest.skip("GEMINI_API_KEY not configured or real API tests disabled.")

    store = ChromaVectorStore(
        persist_dir=settings.chroma_persist_dir,
        collection_name=settings.chroma_collection_name,
        expected_dimensions=settings.gemini_embedding_dimensions,
    )
    if store.count() < 155:
        pytest.skip("Local ChromaDB index not yet populated with 155 articles.")

    constitution = load_constitution()
    bm25 = RetrievalIndex(constitution)
    emb = EmbeddingService(
        api_key=settings.gemini_api_key,
        model_name=settings.gemini_embedding_model,
        dimensions=settings.gemini_embedding_dimensions,
        timeout=settings.gemini_timeout_seconds,
    )
    hybrid = HybridRetrievalService(
        bm25_index=bm25,
        embedding_service=emb,
        vector_store=store,
        bm25_top_k=settings.hybrid_bm25_top_k,
        dense_top_k=settings.hybrid_dense_top_k,
        rrf_k=settings.hybrid_rrf_k,
        dense_min_similarity=settings.dense_min_similarity,
    )

    # Semantic paraphrase that BM25 alone struggles with
    results = hybrid.search(
        "Davlat odamning hayotini himoya qilishi kerakmi?",
        top_k=5,
        relevance_threshold=settings.rag_relevance_threshold,
    )
    assert results
    assert any(r.article.number == 25 for r in results)
    assert results[0].strategy == "hybrid"
    assert format_article_for_embedding(results[0].article)
