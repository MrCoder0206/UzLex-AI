"""Health check endpoint."""

from fastapi import APIRouter, Response

from app.core.config import get_settings
from app.core import lifespan
from app.schemas.health import HealthResponse, ReadinessResponse

router = APIRouter()


@router.get("/health", response_model=HealthResponse, tags=["health"])
def health_check() -> HealthResponse:
    settings = get_settings()
    return HealthResponse(
        status="ok", service=settings.app_name, version=settings.app_version
    )


@router.get("/ready", response_model=ReadinessResponse, tags=["health"])
def readiness_check(response: Response) -> ReadinessResponse:
    """Report whether this process can serve the complete API workload."""
    settings = get_settings()
    corpus_ready = lifespan.constitution_data is not None
    articles = len(lifespan.constitution_data.articles) if corpus_ready else 0
    components = {
        "corpus": corpus_ready and articles > 0,
        "gemini": lifespan.gemini_service is not None,
        "embeddings": lifespan.embedding_service is not None,
        "vector_store": lifespan.vector_store is not None,
        "hybrid_retrieval": lifespan.hybrid_retrieval is not None,
        "rag": lifespan.rag_service is not None,
    }
    ready = all(components.values())
    if not ready:
        response.status_code = 503
    return ReadinessResponse(
        status="ready" if ready else "not_ready",
        service=settings.app_name,
        version=settings.app_version,
        components=components,
        article_count=articles,
    )
