"""Unit tests for the BM25 + exact-lookup retrieval service."""

from __future__ import annotations

import pytest

from app.services.constitution_loader import load_constitution
from app.services.retrieval_service import RetrievalIndex, normalize_apostrophes


@pytest.fixture(scope="module")
def index() -> RetrievalIndex:
    return RetrievalIndex(load_constitution())


def test_apostrophe_normalization() -> None:
    variants = ["oʻzbekiston", "oʼzbekiston", "o‘zbekiston", "o’zbekiston", "o'zbekiston"]
    normalized = {normalize_apostrophes(v) for v in variants}
    assert normalized == {"o'zbekiston"}


def test_exact_article_lookup(index: RetrievalIndex) -> None:
    for query in ("43-modda", "modda 43", "article 43", "43-statya"):
        results = index.search(query, top_k=3)
        assert results
        assert results[0].article.number == 43
        assert results[0].strategy == "exact"
        assert results[0].score == 1.0


def test_apostrophe_variants_return_same_top_article(index: RetrievalIndex) -> None:
    r1 = index.search("taʻlim olish huquqi", top_k=3)
    r2 = index.search("ta'lim olish huquqi", top_k=3)
    r3 = index.search("taʼlim olish huquqi", top_k=3)

    assert r1 and r2 and r3
    assert r1[0].article.number == 50
    assert r2[0].article.number == 50
    assert r3[0].article.number == 50


def test_quality_queries_retrieval(index: RetrievalIndex) -> None:
    # 1. Right to life -> Article 25
    res_life = index.search(
        "Shaxsning yashash huquqi haqida Konstitutsiyada nima deyilgan?",
        top_k=5,
        relevance_threshold=0.18,
    )
    assert any(r.article.number == 25 for r in res_life)
    assert res_life[0].article.number == 25

    # 2. Detention without court order (48 hours) -> Article 27
    res_detention = index.search(
        "Shaxsni sud qarorisiz qancha muddat ushlab turish mumkin?",
        top_k=5,
        relevance_threshold=0.18,
    )
    assert res_detention[0].article.number == 27

    # 3. Freedom of mass media -> Articles 81, 82
    res_media = index.search(
        "Ommaviy axborot vositalari erkinligi qaysi moddalarda belgilangan?",
        top_k=5,
        relevance_threshold=0.18,
    )
    top_numbers = {r.article.number for r in res_media[:3]}
    assert 81 in top_numbers
    assert 82 in top_numbers


def test_unrelated_query_returns_empty_with_threshold(index: RetrievalIndex) -> None:
    res = index.search(
        "Mars sayyorasiga kosmik kema uchirish va koinotda kriptovalyuta mayning qilish tartibi qanday?",
        top_k=5,
        relevance_threshold=0.18,
    )
    assert res == []

    res_200 = index.search(
        "Konstitutsiyaning 200-moddasi nima haqida?",
        top_k=5,
        relevance_threshold=0.18,
    )
    assert res_200 == []


def test_results_sorted_by_descending_relevance(index: RetrievalIndex) -> None:
    res = index.search("fuqarolarning mehnat qilish huquqi", top_k=5)
    scores = [r.score for r in res]
    assert scores == sorted(scores, reverse=True)
