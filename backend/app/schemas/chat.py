"""Chat request / response schemas aligned with TZ §7.2."""

from __future__ import annotations

from pydantic import BaseModel, Field


class ChatRequest(BaseModel):
    message: str = Field(..., min_length=1, max_length=2000, description="User question")
    conversation_id: str | None = Field(None, description="Optional conversation identifier")
    language: str = Field("uz", description="Preferred response language (uz, ru, en)")
    selected_article_id: str | None = Field(
        None, description="Optional article ID for context-specific questions"
    )


class SourceArticle(BaseModel):
    article_number: int
    article_id: str
    title: str = Field(..., description="Original heading, e.g. '1-modda.'")
    section: str
    chapter: str | None = None
    excerpt: str = Field(..., description="Shortened article text")
    relevance_score: float = Field(..., ge=0.0, le=1.0)


class ChatResponse(BaseModel):
    conversation_id: str
    answer: str
    sources: list[SourceArticle]
    confidence: float | None = Field(None, ge=0.0, le=1.0)
    model: str
    request_id: str
