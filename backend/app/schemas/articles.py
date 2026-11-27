"""Article search and detail schemas aligned with TZ §7.3 / §7.4."""

from __future__ import annotations

from pydantic import BaseModel, Field


class ArticleDetail(BaseModel):
    article_number: int
    article_id: str
    title: str
    section: str
    chapter: str | None = None
    text: str


class ArticleSearchResult(BaseModel):
    article_number: int
    article_id: str
    title: str
    section: str
    chapter: str | None = None
    excerpt: str
    relevance_score: float = Field(..., ge=0.0, le=1.0)


class ArticleSearchResponse(BaseModel):
    results: list[ArticleSearchResult]
    total: int
