"""Integration tests for FastAPI endpoints."""

from __future__ import annotations

from unittest.mock import MagicMock

import pytest
from fastapi.testclient import TestClient

from app.core import lifespan
from app.core.exceptions import RateLimitError, ServiceTimeoutError
from app.main import app
from app.services.gemini_service import GeminiService
from app.services.rag_service import RAGService


@pytest.fixture
def client() -> TestClient:
    with TestClient(app) as tc:
        yield tc


def test_health_endpoint(client: TestClient) -> None:
    res = client.get("/api/v1/health")
    assert res.status_code == 200
    assert res.json()["status"] == "ok"


def test_readiness_endpoint_reports_loaded_dependencies(client: TestClient) -> None:
    res = client.get("/api/v1/ready")
    body = res.json()
    assert body["article_count"] == 155
    is_ready = all(body["components"].values())
    assert body["status"] == ("ready" if is_ready else "not_ready")
    assert res.status_code == (200 if is_ready else 503)


def test_article_detail_and_search(client: TestClient) -> None:
    # Detail
    res = client.get("/api/v1/articles/25")
    assert res.status_code == 200
    body = res.json()
    assert body["article_number"] == 25
    assert "Yashash huquqi" in body["text"]

    # Not found
    res_404 = client.get("/api/v1/articles/999")
    assert res_404.status_code == 404

    # Search
    res_search = client.get("/api/v1/articles/search", params={"q": "ta'lim"})
    assert res_search.status_code == 200
    search_data = res_search.json()
    assert search_data["total"] >= 1
    assert search_data["results"][0]["article_number"] == 50


def test_chat_endpoint_with_mocked_gemini(client: TestClient) -> None:
    assert lifespan.retrieval_index is not None
    mock_gemini = MagicMock(spec=GeminiService)
    mock_gemini.generate_answer.return_value = (
        "O'zbekiston Respublikasi Konstitutsiyasining 27-moddasiga ko'ra, "
        "shaxs sudning qarorisiz 48 soatdan ortiq muddat ushlab turilishi mumkin emas."
    )
    original_rag = lifespan.rag_service
    lifespan.rag_service = RAGService(
        retrieval_index=lifespan.retrieval_index,
        gemini_service=mock_gemini,
    )
    try:
        # 1. Valid legal question
        res = client.post(
            "/api/v1/chat",
            json={
                "message": "Shaxsni sud qarorisiz qancha muddat ushlab turish mumkin?",
                "language": "uz",
            },
        )
        assert res.status_code == 200
        data = res.json()
        assert "27-modda" in data["answer"]
        assert data["sources"]
        assert data["sources"][0]["article_number"] == 27
        assert data["sources"][0]["article_id"] == "article-027"
        assert data["sources"][0]["section"]
        assert data["sources"][0]["chapter"]

        # 2. Unrelated question -> no Gemini call, empty sources
        mock_gemini.generate_answer.reset_mock()
        res_empty = client.post(
            "/api/v1/chat",
            json={
                "message": "Mars sayyorasiga kosmik kema uchirish va koinotda kriptovalyuta mayning qilish tartibi qanday?",
                "language": "uz",
            },
        )
        assert res_empty.status_code == 200
        empty_data = res_empty.json()
        assert empty_data["sources"] == []
        assert empty_data["confidence"] == 0.0
        mock_gemini.generate_answer.assert_not_called()

        # 3. Gemini rate limit -> 429
        mock_gemini.generate_answer.side_effect = RateLimitError()
        res_429 = client.post(
            "/api/v1/chat",
            json={"message": "25-modda haqida aytib ber", "language": "uz"},
        )
        assert res_429.status_code == 429
        assert res_429.json()["error"]["code"] == "rate_limit_exceeded"

        # 4. Gemini timeout -> 504
        mock_gemini.generate_answer.side_effect = ServiceTimeoutError()
        res_504 = client.post(
            "/api/v1/chat",
            json={"message": "25-modda haqida aytib ber", "language": "uz"},
        )
        assert res_504.status_code == 504
        assert res_504.json()["error"]["code"] == "upstream_timeout"
    finally:
        lifespan.rag_service = original_rag


def test_chat_endpoint_missing_api_key_returns_503(client: TestClient) -> None:
    original_rag = lifespan.rag_service
    lifespan.rag_service = None
    try:
        res = client.post(
            "/api/v1/chat",
            json={"message": "25-modda nima?", "language": "uz"},
        )
        assert res.status_code == 503
        assert res.json()["error"]["code"] == "service_not_configured"
    finally:
        lifespan.rag_service = original_rag


def test_chat_endpoint_validation_errors(client: TestClient) -> None:
    res_empty = client.post("/api/v1/chat", json={"message": ""})
    assert res_empty.status_code == 422

    res_long = client.post("/api/v1/chat", json={"message": "x" * 2001})
    assert res_long.status_code == 422
