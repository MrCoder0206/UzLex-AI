"""Constitution article search and detail endpoints aligned with TZ §7.3 / §7.4."""

from __future__ import annotations

from fastapi import APIRouter, Query

from app.core import lifespan
from app.core.exceptions import CorpusNotLoadedError, NotFoundError
from app.schemas.articles import (
    ArticleDetail,
    ArticleSearchResponse,
    ArticleSearchResult,
)

router = APIRouter(prefix="/articles", tags=["articles"])


@router.get("/search", response_model=ArticleSearchResponse)
def search_articles(
    q: str = Query(..., min_length=1, max_length=500, description="Search query"),
    article_number: int | None = Query(None, ge=1, le=155),
    limit: int = Query(10, ge=1, le=50),
) -> ArticleSearchResponse:
    """Search Constitution articles by number or keyword."""
    if lifespan.constitution_data is None or lifespan.retrieval_index is None:
        raise CorpusNotLoadedError()

    if article_number is not None:
        art = lifespan.constitution_data.article_by_number(article_number)
        if not art:
            return ArticleSearchResponse(results=[], total=0)
        excerpt = art.text[:200].rsplit(" ", 1)[0] + "…" if len(art.text) > 200 else art.text
        return ArticleSearchResponse(
            results=[
                ArticleSearchResult(
                    article_number=art.number,
                    article_id=art.id,
                    title=art.original_heading,
                    section=art.section_title,
                    chapter=art.chapter_title,
                    excerpt=excerpt,
                    relevance_score=1.0,
                )
            ],
            total=1,
        )

    results = lifespan.retrieval_index.search(query=q, top_k=limit, relevance_threshold=0.01)
    mapped = []
    for res in results:
        art = res.article
        excerpt = art.text[:200].rsplit(" ", 1)[0] + "…" if len(art.text) > 200 else art.text
        mapped.append(
            ArticleSearchResult(
                article_number=art.number,
                article_id=art.id,
                title=art.original_heading,
                section=art.section_title,
                chapter=art.chapter_title,
                excerpt=excerpt,
                relevance_score=round(res.score, 4),
            )
        )
    return ArticleSearchResponse(results=mapped, total=len(mapped))


@router.get("/{article_number}", response_model=ArticleDetail)
def get_article(article_number: int) -> ArticleDetail:
    """Fetch a single Constitution article by its number (1–155)."""
    if lifespan.constitution_data is None:
        raise CorpusNotLoadedError()

    art = lifespan.constitution_data.article_by_number(article_number)
    if not art:
        raise NotFoundError(f"Article {article_number} not found.")

    return ArticleDetail(
        article_number=art.number,
        article_id=art.id,
        title=art.original_heading,
        section=art.section_title,
        chapter=art.chapter_title,
        text=art.text,
    )
