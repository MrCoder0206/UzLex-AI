"""Gemini embedding service using the official google-genai SDK.

Supports document and query embeddings via ``gemini-embedding-001`` with:
- Retrieval task types (``RETRIEVAL_DOCUMENT`` / ``RETRIEVAL_QUERY``)
- Configurable output dimensionality
- L2 vector normalization for cosine similarity
- Batch embedding with dimension and count validation
- Explicit error mapping for API, timeout, auth, and rate-limit failures
"""

from __future__ import annotations

import logging
import math
import time
from typing import TYPE_CHECKING, Sequence

import httpx
from google import genai
from google.genai import errors as genai_errors
from google.genai import types as genai_types

from app.core.exceptions import (
    ApplicationError,
    ConfigurationError,
    ExternalServiceError,
    RateLimitError,
    ServiceTimeoutError,
)

if TYPE_CHECKING:
    from app.services.constitution_loader import Article

logger = logging.getLogger(__name__)

TASK_TYPE_DOCUMENT = "RETRIEVAL_DOCUMENT"
TASK_TYPE_QUERY = "RETRIEVAL_QUERY"


def format_article_for_embedding(article: Article) -> str:
    """Build the full searchable representation of an article for embedding."""
    heading = article.original_heading.strip()
    if str(article.number) not in heading:
        heading = f"{article.number}-modda. {heading}".strip()

    parts = [heading]
    if article.section_title:
        parts.append(f"Bo'lim {article.section_number}: {article.section_title}")
    if article.chapter_title:
        parts.append(f"Bob {article.chapter_number}: {article.chapter_title}")
    parts.append(article.text.strip())
    return "\n".join(parts)


def l2_normalize(vector: Sequence[float]) -> list[float]:
    """Return the L2-normalized vector, raising ExternalServiceError on zero norm."""
    norm = math.sqrt(sum(float(x) * float(x) for x in vector))
    if norm <= 0.0 or math.isnan(norm) or math.isinf(norm):
        raise ExternalServiceError("Embedding vector has invalid zero or non-finite norm.")
    return [float(x) / norm for x in vector]


class EmbeddingService:
    """Reusable embedding service backed by Gemini ``gemini-embedding-001``."""

    def __init__(
        self,
        api_key: str,
        model_name: str = "gemini-embedding-001",
        dimensions: int = 768,
        batch_size: int = 50,
        timeout: int = 30,
        normalize: bool = True,
        client: genai.Client | None = None,
    ) -> None:
        if not api_key and client is None:
            raise ConfigurationError(
                "GEMINI_API_KEY is not configured on the server."
            )
        if dimensions <= 0:
            raise ValueError("Embedding dimensions must be positive.")
        if batch_size <= 0:
            raise ValueError("Embedding batch_size must be positive.")

        self._model_name = model_name
        self._dimensions = dimensions
        self._batch_size = batch_size
        self._timeout = timeout
        self._normalize = normalize
        self._client = client or genai.Client(
            api_key=api_key,
            http_options=genai_types.HttpOptions(timeout=timeout * 1000),
        )
        logger.info(
            "EmbeddingService initialised with model=%s dimensions=%d batch_size=%d",
            model_name,
            dimensions,
            batch_size,
        )

    @property
    def model_name(self) -> str:
        return self._model_name

    @property
    def dimensions(self) -> int:
        return self._dimensions

    def embed_document(self, text: str, title: str | None = None) -> list[float]:
        """Generate a normalized embedding for a single document."""
        cleaned = text.strip()
        if not cleaned:
            raise ValueError("Document text for embedding cannot be empty.")

        vectors = self._call_embed_content(
            contents=cleaned,
            task_type=TASK_TYPE_DOCUMENT,
            title=title,
        )
        if len(vectors) != 1:
            raise ExternalServiceError(
                f"Expected 1 embedding vector, got {len(vectors)}."
            )
        return vectors[0]

    def embed_documents(
        self,
        texts: Sequence[str],
        max_rate_limit_retries: int = 2,
        retry_base_delay: float = 2.0,
    ) -> list[list[float]]:
        """Generate normalized embeddings for a sequence of documents in batches."""
        if not texts:
            return []

        cleaned_texts = [t.strip() for t in texts]
        if any(not t for t in cleaned_texts):
            raise ValueError("Document texts for batch embedding cannot contain empty items.")

        all_vectors: list[list[float]] = []
        for start in range(0, len(cleaned_texts), self._batch_size):
            batch = cleaned_texts[start : start + self._batch_size]
            attempt = 0
            while True:
                try:
                    vectors = self._call_embed_content(
                        contents=batch,
                        task_type=TASK_TYPE_DOCUMENT,
                    )
                    break
                except RateLimitError:
                    if attempt >= max_rate_limit_retries:
                        raise
                    delay = retry_base_delay * (2**attempt)
                    logger.warning(
                        "Embedding rate limit hit on batch %d..%d; retrying in %.1fs",
                        start,
                        start + len(batch),
                        delay,
                    )
                    time.sleep(delay)
                    attempt += 1

            if len(vectors) != len(batch):
                raise ExternalServiceError(
                    f"Batch embedding count mismatch: sent {len(batch)}, got {len(vectors)}."
                )
            all_vectors.extend(vectors)

        return all_vectors

    def embed_query(self, query: str) -> list[float]:
        """Generate a normalized embedding for a user search query."""
        cleaned = query.strip()
        if not cleaned:
            raise ApplicationError(
                "Query cannot be empty.",
                status_code=422,
                error_code="empty_question",
            )

        vectors = self._call_embed_content(
            contents=cleaned,
            task_type=TASK_TYPE_QUERY,
        )
        if len(vectors) != 1:
            raise ExternalServiceError(
                f"Expected 1 query embedding vector, got {len(vectors)}."
            )
        return vectors[0]

    def _call_embed_content(
        self,
        contents: str | list[str],
        task_type: str,
        title: str | None = None,
    ) -> list[list[float]]:
        """Invoke google-genai embed_content and validate/normalize outputs."""
        config_kwargs: dict[str, object] = {
            "task_type": task_type,
            "output_dimensionality": self._dimensions,
        }
        if title and isinstance(contents, str):
            config_kwargs["title"] = title

        try:
            response = self._client.models.embed_content(
                model=self._model_name,
                contents=contents,
                config=genai_types.EmbedContentConfig(**config_kwargs),
            )
        except (TimeoutError, httpx.TimeoutException) as exc:
            logger.warning("Gemini embedding request timed out after %ds", self._timeout)
            raise ServiceTimeoutError(
                "Embedding service timed out. Please try again."
            ) from exc
        except genai_errors.APIError as exc:
            status = getattr(exc, "code", None)
            logger.warning("Gemini embedding APIError status=%s", status)
            if status == 429:
                raise RateLimitError(
                    "Embedding service rate limit or quota exceeded. Please try again later."
                ) from exc
            if status in (401, 403):
                raise ConfigurationError(
                    "Embedding service authentication failed."
                ) from exc
            raise ExternalServiceError(
                "Embedding service returned an upstream error."
            ) from exc
        except (OSError, httpx.HTTPError) as exc:
            logger.warning(
                "Network error communicating with Gemini embedding API: %s",
                type(exc).__name__,
            )
            raise ExternalServiceError(
                "Unable to reach embedding service. Check network connection."
            ) from exc
        except Exception as exc:
            logger.exception(
                "Unexpected error during Gemini embedding call: %s",
                type(exc).__name__,
            )
            raise ExternalServiceError(
                "Embedding service failed unexpectedly."
            ) from exc

        embeddings = getattr(response, "embeddings", None)
        if not embeddings:
            raise ExternalServiceError("Embedding API returned no embeddings.")

        validated: list[list[float]] = []
        for item in embeddings:
            values = getattr(item, "values", None)
            if not values:
                raise ExternalServiceError("Embedding API returned an empty vector.")
            if len(values) != self._dimensions:
                raise ExternalServiceError(
                    f"Embedding dimension mismatch: expected {self._dimensions}, got {len(values)}."
                )
            vector = [float(v) for v in values]
            if self._normalize:
                vector = l2_normalize(vector)
            validated.append(vector)

        return validated
