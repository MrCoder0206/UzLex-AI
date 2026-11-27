"""RAG orchestration service — ties retrieval and generation together.

Flow:
1. Accept user question.
2. Run retrieval to find relevant Constitution articles.
3. If relevant articles found → send them as context to Gemini.
4. If no relevant articles → return a "no information found" answer
   without calling Gemini (saves quota).
5. Build the structured ChatResponse with sources.
"""

from __future__ import annotations

import logging
import uuid
from typing import Protocol

from app.core.config import get_settings
from app.core.exceptions import ApplicationError
from app.schemas.chat import ChatResponse, SourceArticle
from app.services.constitution_loader import Article, ConstitutionData
from app.services.gemini_service import GeminiService
from app.services.retrieval_service import RetrievalResult


class RetrievalBackend(Protocol):
    """Protocol satisfied by both BM25 RetrievalIndex and HybridRetrievalService."""

    @property
    def constitution(self) -> ConstitutionData: ...

    def search(
        self,
        query: str,
        top_k: int = 5,
        relevance_threshold: float = 0.0,
    ) -> list[RetrievalResult]: ...

logger = logging.getLogger(__name__)

_NO_CONTEXT_ANSWER = {
    "uz": (
        "Berilgan savolga mos Konstitutsiya moddalari topilmadi. "
        "Iltimos, savolni aniqroq ifodalab ko'ring yoki "
        "O'zbekiston Respublikasi Konstitutsiyasiga oid savol bering."
    ),
    "ru": (
        "По вашему вопросу не найдены соответствующие статьи Конституции. "
        "Пожалуйста, переформулируйте вопрос или задайте вопрос, "
        "связанный с Конституцией Республики Узбекистан."
    ),
    "en": (
        "No relevant Constitution articles were found for your question. "
        "Please rephrase your question or ask about the Constitution "
        "of the Republic of Uzbekistan."
    ),
}

# Minimum score threshold — articles below this are discarded
_DEFAULT_RELEVANCE_THRESHOLD = 0.05


def _make_source(article: Article, score: float) -> SourceArticle:
    excerpt = article.text
    if len(excerpt) > 200:
        excerpt = excerpt[:200].rsplit(" ", 1)[0] + "…"
    return SourceArticle(
        article_number=article.number,
        article_id=article.id,
        title=article.original_heading,
        section=article.section_title,
        chapter=article.chapter_title,
        excerpt=excerpt,
        relevance_score=round(score, 4),
    )


_REFUSAL_MARKERS = (
    "berilgan kontekstda bu savolga tegishli ma'lumot topilmadi",
    "joriy bilim bazasiga kiritilmagan",
    "kontekstda bu savolga tegishli ma'lumot topilmadi",
    "в предоставленном контексте нет информации",
    "не включен в текущую базу знаний",
    "no relevant information was found in the provided context",
    "not included in the current knowledge base",
)


def _is_refusal_answer(answer_text: str) -> bool:
    lowered = answer_text.lower()
    return any(marker in lowered for marker in _REFUSAL_MARKERS)


class RAGService:
    """Orchestrates the full Retrieval-Augmented Generation pipeline."""

    def __init__(
        self,
        retrieval_index: RetrievalBackend,
        gemini_service: GeminiService,
    ) -> None:
        self._index = retrieval_index
        self._gemini = gemini_service

    def answer(
        self,
        question: str,
        language: str = "uz",
        selected_article_id: str | None = None,
        conversation_id: str | None = None,
        top_k: int | None = None,
        relevance_threshold: float | None = None,
    ) -> ChatResponse:
        settings = get_settings()
        cleaned_question = question.strip()
        if not cleaned_question:
            raise ApplicationError("Question cannot be empty.", status_code=422, error_code="empty_question")
        if len(cleaned_question) > settings.max_question_length:
            raise ApplicationError(
                f"Question exceeds maximum length of {settings.max_question_length} characters.",
                status_code=422,
                error_code="question_too_long",
            )

        effective_top_k = top_k if top_k is not None else settings.rag_top_k
        effective_threshold = (
            relevance_threshold
            if relevance_threshold is not None
            else settings.rag_relevance_threshold
        )

        request_id = uuid.uuid4().hex[:12]
        conv_id = conversation_id or uuid.uuid4().hex

        # 1. Retrieval
        results: list[RetrievalResult] = self._index.search(
            query=cleaned_question,
            top_k=effective_top_k,
            relevance_threshold=effective_threshold,
        )

        # If a specific article was selected, prepend it
        if selected_article_id:
            art = self._index.constitution.article_by_id(selected_article_id)
            if art and not any(r.article.id == selected_article_id for r in results):
                results.insert(
                    0,
                    RetrievalResult(article=art, score=1.0, strategy="exact"),
                )

        sources = [_make_source(r.article, r.score) for r in results]
        retrieved_articles = [r.article for r in results]

        # 2. Generation (or fallback)
        if not retrieved_articles:
            answer_text = _NO_CONTEXT_ANSWER.get(language, _NO_CONTEXT_ANSWER["uz"])
            confidence = 0.0
        else:
            answer_text = self._gemini.generate_answer(
                user_question=cleaned_question,
                retrieved_articles=retrieved_articles,
                language=language,
            )
            if _is_refusal_answer(answer_text):
                sources = []
                confidence = 0.0
            else:
                # Heuristic confidence based on best retrieval score
                confidence = round(results[0].score, 4) if results else 0.0

        return ChatResponse(
            conversation_id=conv_id,
            answer=answer_text,
            sources=sources,
            confidence=confidence,
            model=settings.gemini_model,
            request_id=request_id,
        )
