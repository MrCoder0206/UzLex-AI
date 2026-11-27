"""Application lifespan: initialise heavy resources once at startup.

Creates the shared ``ConstitutionData``, ``RetrievalIndex`` (BM25),
``EmbeddingService``, ``ChromaVectorStore``, ``HybridRetrievalService``,
``GeminiService``, and ``RAGService`` singletons used by endpoint handlers.
"""

from __future__ import annotations

import logging
import time
from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI

from app.core.config import get_settings
from app.core.exceptions import ApplicationError
from app.services.constitution_loader import ConstitutionData, load_constitution
from app.services.embedding_service import EmbeddingService
from app.services.gemini_service import GeminiService
from app.services.rag_service import RAGService
from app.services.retrieval_service import HybridRetrievalService, RetrievalIndex
from app.services.vector_store_service import ChromaVectorStore

logger = logging.getLogger(__name__)


def _log_stage(name: str, started_at: float) -> None:
    logger.info("Startup stage completed: %s duration_ms=%.1f", name, (time.perf_counter() - started_at) * 1000)

# Module-level singletons populated by the lifespan
constitution_data: ConstitutionData | None = None
retrieval_index: RetrievalIndex | None = None
embedding_service: EmbeddingService | None = None
vector_store: ChromaVectorStore | None = None
hybrid_retrieval: HybridRetrievalService | None = None
gemini_service: GeminiService | None = None
rag_service: RAGService | None = None


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    """Startup / shutdown lifecycle hook."""
    logger.info("Application lifespan entered")
    global constitution_data, retrieval_index, embedding_service, vector_store, hybrid_retrieval, gemini_service, rag_service

    settings_started = time.perf_counter()
    settings = get_settings()
    _log_stage("settings_load", settings_started)
    startup_started = time.perf_counter()

    # 1. Load constitution
    stage_started = time.perf_counter()
    constitution_data = load_constitution()
    logger.info("Constitution loaded: %d articles", len(constitution_data.articles))
    _log_stage("constitution_load", stage_started)

    # 2. Build BM25 sparse retrieval index
    stage_started = time.perf_counter()
    retrieval_index = RetrievalIndex(constitution_data)
    _log_stage("bm25_initialization", stage_started)

    # 3. Initialise Gemini LLM & Embedding services (graceful if key missing)
    try:
        stage_started = time.perf_counter()
        gemini_service = GeminiService(
            api_key=settings.gemini_api_key,
            model_name=settings.gemini_model,
            timeout=settings.gemini_timeout_seconds,
        )
        _log_stage("gemini_client_initialization", stage_started)
    except (ApplicationError, ValueError) as exc:
        logger.warning("Gemini LLM not available: %s", exc)
        gemini_service = None

    try:
        stage_started = time.perf_counter()
        embedding_service = EmbeddingService(
            api_key=settings.gemini_api_key,
            model_name=settings.gemini_embedding_model,
            dimensions=settings.gemini_embedding_dimensions,
            batch_size=settings.gemini_embedding_batch_size,
            timeout=settings.gemini_timeout_seconds,
        )
        _log_stage("embedding_client_initialization", stage_started)
    except (ApplicationError, ValueError) as exc:
        logger.warning("Gemini Embedding service not available: %s", exc)
        embedding_service = None

    # 4. Initialise persistent ChromaDB vector store and sync index
    try:
        stage_started = time.perf_counter()
        vector_store = ChromaVectorStore(
            persist_dir=settings.chroma_persist_dir,
            collection_name=settings.chroma_collection_name,
            expected_dimensions=settings.gemini_embedding_dimensions,
        )
        _log_stage("chroma_initialization", stage_started)
    except ApplicationError as exc:
        logger.error("Vector store initialization failed: %s", exc.message)
        vector_store = None

    if embedding_service is not None and vector_store is not None:
        try:
            stage_started = time.perf_counter()
            stats = vector_store.sync_constitution(
                constitution=constitution_data,
                embedding_service=embedding_service,
            )
            _log_stage("vector_index_sync", stage_started)
            logger.info(
                "Vector store synced: total=%d reused=%d embedded=%d deleted=%d",
                stats.total_articles,
                stats.reused_count,
                stats.embedded_count,
                stats.deleted_count,
            )
            hybrid_retrieval = HybridRetrievalService(
                bm25_index=retrieval_index,
                embedding_service=embedding_service,
                vector_store=vector_store,
                bm25_top_k=settings.hybrid_bm25_top_k,
                dense_top_k=settings.hybrid_dense_top_k,
                rrf_k=settings.hybrid_rrf_k,
                dense_min_similarity=settings.dense_min_similarity,
            )
        except ApplicationError as exc:
            logger.error(
                "Hybrid RAG initialization failed during vector sync: %s", exc.message
            )
            hybrid_retrieval = None
    else:
        hybrid_retrieval = None
        logger.warning(
            "Hybrid retrieval is NOT active (embedding_service=%s, vector_store=%s)",
            embedding_service is not None,
            vector_store is not None,
        )

    # 5. Build RAG service (requires both Gemini LLM and Hybrid retrieval)
    if gemini_service is not None and hybrid_retrieval is not None:
        rag_service = RAGService(
            retrieval_index=hybrid_retrieval,
            gemini_service=gemini_service,
        )
        logger.info("Hybrid RAG service is active (BM25 + Gemini Embeddings + ChromaDB RRF)")
    else:
        rag_service = None
        logger.warning(
            "RAG service not available (gemini_service=%s, hybrid_retrieval=%s)",
            gemini_service is not None,
            hybrid_retrieval is not None,
        )

    logger.info("Application startup complete duration_ms=%.1f", (time.perf_counter() - startup_started) * 1000)
    yield

    logger.info("Application shutting down")
