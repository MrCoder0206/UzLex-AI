"""Evaluate BM25-only, Dense-only, and Hybrid RRF retrieval on the UzLex evaluation dataset.

Usage:
    cd backend
    .venv/bin/python -m evaluation.evaluate_retrieval
"""

from __future__ import annotations

import json
import statistics
import time
from pathlib import Path
from typing import Callable

from app.core.config import get_settings
from app.services.constitution_loader import load_constitution
from app.services.embedding_service import EmbeddingService
from app.services.retrieval_service import (
    HybridRetrievalService,
    RetrievalIndex,
    RetrievalResult,
)
from app.services.vector_store_service import ChromaVectorStore

_DATASET_PATH = Path(__file__).resolve().parent / "eval_dataset.json"


def _compute_metrics(
    dataset: list[dict],
    search_fn: Callable[[str], list[RetrievalResult]],
) -> dict[str, object]:
    recall_3_scores: list[float] = []
    recall_5_scores: list[float] = []
    mrr_scores: list[float] = []
    hit_5_scores: list[float] = []
    latencies_ms: list[float] = []
    negative_total = 0
    negative_rejected = 0
    per_category: dict[str, list[float]] = {}
    failures: list[dict] = []

    for item in dataset:
        q = item["question"]
        expected = set(item["expected_articles"])
        cat = item["category"]

        t0 = time.perf_counter()
        results = search_fn(q)
        elapsed_ms = (time.perf_counter() - t0) * 1000.0
        latencies_ms.append(elapsed_ms)

        retrieved_nums = [r.article.number for r in results]

        if not expected:
            negative_total += 1
            if not retrieved_nums:
                negative_rejected += 1
            else:
                failures.append(
                    {
                        "id": item["id"],
                        "category": cat,
                        "question": q,
                        "expected": [],
                        "got": retrieved_nums[:5],
                    }
                )
            continue

        top3 = set(retrieved_nums[:3])
        top5 = set(retrieved_nums[:5])
        r3 = len(expected & top3) / len(expected)
        r5 = len(expected & top5) / len(expected)
        hit5 = 1.0 if (expected & top5) else 0.0

        rr = 0.0
        for rank, num in enumerate(retrieved_nums[:5], start=1):
            if num in expected:
                rr = 1.0 / rank
                break

        recall_3_scores.append(r3)
        recall_5_scores.append(r5)
        hit_5_scores.append(hit5)
        mrr_scores.append(rr)
        per_category.setdefault(cat, []).append(hit5)

        if hit5 == 0.0:
            failures.append(
                {
                    "id": item["id"],
                    "category": cat,
                    "question": q,
                    "expected": sorted(expected),
                    "got": retrieved_nums[:5],
                }
            )

    sorted_lat = sorted(latencies_ms)
    p95_idx = min(len(sorted_lat) - 1, int(0.95 * len(sorted_lat)))

    return {
        "positive_questions": len(recall_5_scores),
        "recall_at_3": round(statistics.mean(recall_3_scores), 4),
        "recall_at_5": round(statistics.mean(recall_5_scores), 4),
        "mrr": round(statistics.mean(mrr_scores), 4),
        "hit_rate_at_5": round(statistics.mean(hit_5_scores), 4),
        "negative_rejection": f"{negative_rejected}/{negative_total}",
        "avg_latency_ms": round(statistics.mean(latencies_ms), 2),
        "p95_latency_ms": round(sorted_lat[p95_idx], 2),
        "category_hit_rate_at_5": {
            k: round(statistics.mean(v), 4) for k, v in per_category.items()
        },
        "failures": failures,
    }


def main() -> None:
    dataset = json.loads(_DATASET_PATH.read_text(encoding="utf-8"))
    settings = get_settings()
    constitution = load_constitution()
    bm25 = RetrievalIndex(constitution)
    emb = EmbeddingService(
        api_key=settings.gemini_api_key,
        model_name=settings.gemini_embedding_model,
        dimensions=settings.gemini_embedding_dimensions,
        timeout=settings.gemini_timeout_seconds,
    )
    store = ChromaVectorStore(
        persist_dir=settings.chroma_persist_dir,
        collection_name=settings.chroma_collection_name,
        expected_dimensions=settings.gemini_embedding_dimensions,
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

    print(f"Evaluating on {len(dataset)} questions (Chroma count={store.count()})...")

    bm25_metrics = _compute_metrics(
        dataset,
        lambda q: bm25.search(q, top_k=5, relevance_threshold=settings.rag_relevance_threshold),
    )
    dense_metrics = _compute_metrics(
        dataset,
        lambda q: hybrid.search_dense(q, top_k=5, min_similarity=settings.dense_min_similarity)
        if not any(n > 155 or n < 1 for n in __import__("app.services.retrieval_service", fromlist=["_extract_raw_article_numbers"])._extract_raw_article_numbers(q))
        else [],
    )
    hybrid_metrics = _compute_metrics(
        dataset,
        lambda q: hybrid.search(q, top_k=5, relevance_threshold=settings.rag_relevance_threshold),
    )

    report = {
        "bm25_only": bm25_metrics,
        "dense_only": dense_metrics,
        "hybrid_rrf": hybrid_metrics,
    }
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
