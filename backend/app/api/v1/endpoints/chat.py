"""AI Chat endpoint aligned with TZ §7.2."""

from __future__ import annotations

from fastapi import APIRouter

from app.core import lifespan
from app.core.exceptions import ConfigurationError, CorpusNotLoadedError
from app.schemas.chat import ChatRequest, ChatResponse

router = APIRouter()


@router.post("/chat", response_model=ChatResponse, tags=["chat"])
def chat(request: ChatRequest) -> ChatResponse:
    """Answer a user question about the Constitution using RAG + Gemini."""
    if lifespan.constitution_data is None or lifespan.retrieval_index is None:
        raise CorpusNotLoadedError()

    if lifespan.rag_service is None:
        raise ConfigurationError(
            "AI service is not configured. Missing GEMINI_API_KEY."
        )

    return lifespan.rag_service.answer(
        question=request.message,
        language=request.language,
        selected_article_id=request.selected_article_id,
        conversation_id=request.conversation_id,
    )
