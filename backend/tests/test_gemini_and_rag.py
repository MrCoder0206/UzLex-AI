"""Unit tests for GeminiService, Pydantic schemas and RAGService."""

from __future__ import annotations

from types import SimpleNamespace
from unittest.mock import MagicMock

import httpx
import pytest
from google.genai import errors as genai_errors
from pydantic import ValidationError

from app.core.exceptions import (
    ApplicationError,
    ConfigurationError,
    ExternalServiceError,
    RateLimitError,
    ServiceTimeoutError,
)
from app.schemas.chat import ChatRequest
from app.services.constitution_loader import load_constitution
from app.services.gemini_service import GeminiService
from app.services.rag_service import RAGService
from app.services.retrieval_service import RetrievalIndex


def test_chat_request_validation() -> None:
    with pytest.raises(ValidationError):
        ChatRequest(message="")

    with pytest.raises(ValidationError):
        ChatRequest(message="a" * 2001)

    valid = ChatRequest(message="50-modda nima?", language="uz")
    assert valid.message == "50-modda nima?"


def test_gemini_service_requires_api_key() -> None:
    with pytest.raises(ConfigurationError):
        GeminiService(api_key="", model_name="gemini-3.5-flash-lite")


def test_gemini_service_generate_answer_success() -> None:
    mock_client = MagicMock()
    mock_client.models.generate_content.return_value = SimpleNamespace(
        text="  50-moddada ta'lim olish huquqi belgilangan.  "
    )
    service = GeminiService(
        api_key="dummy",
        model_name="gemini-3.5-flash-lite",
        client=mock_client,
    )
    data = load_constitution()
    art_50 = data.article_by_number(50)
    assert art_50 is not None

    answer = service.generate_answer(
        user_question="Ta'lim huquqi qaysi moddada?",
        retrieved_articles=[art_50],
        language="uz",
    )
    assert answer == "50-moddada ta'lim olish huquqi belgilangan."
    mock_client.models.generate_content.assert_called_once()


def test_gemini_service_error_mapping() -> None:
    mock_client = MagicMock()
    service = GeminiService(
        api_key="dummy",
        model_name="gemini-3.5-flash-lite",
        client=mock_client,
    )
    data = load_constitution()
    art_1 = data.article_by_number(1)
    assert art_1 is not None

    # Timeout
    mock_client.models.generate_content.side_effect = httpx.ReadTimeout("timed out")
    with pytest.raises(ServiceTimeoutError):
        service.generate_answer("test", [art_1])

    # Rate limit (429)
    api_err_429 = genai_errors.APIError(429, {"error": {"message": "quota"}}, None)
    mock_client.models.generate_content.side_effect = api_err_429
    with pytest.raises(RateLimitError):
        service.generate_answer("test", [art_1])

    # Auth error (401)
    api_err_401 = genai_errors.APIError(401, {"error": {"message": "bad key"}}, None)
    mock_client.models.generate_content.side_effect = api_err_401
    with pytest.raises(ConfigurationError):
        service.generate_answer("test", [art_1])

    # Empty response
    mock_client.models.generate_content.side_effect = None
    mock_client.models.generate_content.return_value = SimpleNamespace(text="   ")
    with pytest.raises(ExternalServiceError):
        service.generate_answer("test", [art_1])


def test_rag_service_orchestration_and_no_context_fallback() -> None:
    data = load_constitution()
    index = RetrievalIndex(data)
    mock_gemini = MagicMock(spec=GeminiService)
    mock_gemini.generate_answer.return_value = "25-moddaga ko'ra yashash huquqi ajralmasdir."

    rag = RAGService(retrieval_index=index, gemini_service=mock_gemini)

    # Normal query -> Gemini called, sources populated
    resp = rag.answer("Shaxsning yashash huquqi haqida Konstitutsiyada nima deyilgan?")
    assert "25-modda" in resp.answer
    assert resp.sources
    assert resp.sources[0].article_number == 25
    mock_gemini.generate_answer.assert_called_once()

    # Unrelated query -> Gemini NOT called
    mock_gemini.generate_answer.reset_mock()
    no_ctx = rag.answer(
        "Mars sayyorasiga kosmik kema uchirish va koinotda kriptovalyuta mayning qilish tartibi qanday?"
    )
    assert no_ctx.sources == []
    assert no_ctx.confidence == 0.0
    assert "topilmadi" in no_ctx.answer.lower()
    mock_gemini.generate_answer.assert_not_called()

    # Whitespace-only query -> ApplicationError
    with pytest.raises(ApplicationError):
        rag.answer("   ")

    # Gemini refusal -> sources cleared and confidence 0.0
    mock_gemini.generate_answer.return_value = (
        "Berilgan kontekstda bu savolga tegishli ma'lumot topilmadi."
    )
    refused = rag.answer("Bugun Toshkentda ob-havo qanday?")
    assert refused.sources == []
    assert refused.confidence == 0.0
