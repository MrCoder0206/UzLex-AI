"""CLI command to build or rebuild the ChromaDB Constitution vector index.

Usage:
    python -m app.cli.index_constitution
    python -m app.cli.index_constitution --rebuild
"""

from __future__ import annotations

import argparse
import logging
import sys

from app.core.config import get_settings
from app.core.exceptions import ApplicationError
from app.core.logging import configure_logging
from app.services.constitution_loader import load_constitution
from app.services.embedding_service import EmbeddingService
from app.services.vector_store_service import ChromaVectorStore


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Index Uzbekistan Constitution articles into ChromaDB using Gemini embeddings."
    )
    parser.add_argument(
        "--rebuild",
        action="store_true",
        help="Drop and rebuild the ChromaDB collection from scratch.",
    )
    args = parser.parse_args(argv)

    configure_logging()
    logger = logging.getLogger(__name__)
    settings = get_settings()

    try:
        constitution = load_constitution()
        embedding_service = EmbeddingService(
            api_key=settings.gemini_api_key,
            model_name=settings.gemini_embedding_model,
            dimensions=settings.gemini_embedding_dimensions,
            batch_size=settings.gemini_embedding_batch_size,
            timeout=settings.gemini_timeout_seconds,
        )
        vector_store = ChromaVectorStore(
            persist_dir=settings.chroma_persist_dir,
            collection_name=settings.chroma_collection_name,
            expected_dimensions=settings.gemini_embedding_dimensions,
        )
        stats = vector_store.sync_constitution(
            constitution=constitution,
            embedding_service=embedding_service,
            force_rebuild=args.rebuild,
            batch_size=settings.gemini_embedding_batch_size,
            max_rate_limit_retries=3,
            retry_base_delay=20.0,
        )
        vector_store.validate_dimensions()
    except ApplicationError as exc:
        logger.error("Indexing failed: %s", exc.message)
        return 1

    print(
        f"Indexing complete: total={stats.total_articles}, "
        f"embedded={stats.embedded_count}, reused={stats.reused_count}, "
        f"deleted={stats.deleted_count}, rebuilt={stats.rebuilt}, "
        f"store_path={vector_store.persist_path}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
