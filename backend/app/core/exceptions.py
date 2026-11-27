"""Application-level exception foundation."""

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse


class ApplicationError(Exception):
    """Expected application error safe to return to an API client."""

    def __init__(
        self,
        message: str,
        status_code: int = 400,
        error_code: str = "application_error",
    ) -> None:
        super().__init__(message)
        self.message = message
        self.status_code = status_code
        self.error_code = error_code


class ConfigurationError(ApplicationError):
    """Raised when required server configuration (e.g. API key) is missing."""

    def __init__(self, message: str = "AI service is not configured.") -> None:
        super().__init__(message=message, status_code=503, error_code="service_not_configured")


class CorpusNotLoadedError(ApplicationError):
    """Raised when the constitution corpus is not available."""

    def __init__(self, message: str = "Constitution corpus is not loaded.") -> None:
        super().__init__(message=message, status_code=503, error_code="corpus_not_loaded")


class NotFoundError(ApplicationError):
    """Raised when a requested resource (e.g. article) is not found."""

    def __init__(self, message: str = "Resource not found.") -> None:
        super().__init__(message=message, status_code=404, error_code="not_found")


class RateLimitError(ApplicationError):
    """Raised when upstream AI quota or rate limit is exceeded."""

    def __init__(
        self, message: str = "AI service rate limit or quota exceeded. Please try again later."
    ) -> None:
        super().__init__(message=message, status_code=429, error_code="rate_limit_exceeded")


class ServiceTimeoutError(ApplicationError):
    """Raised when upstream AI service times out."""

    def __init__(
        self, message: str = "AI service timed out. Please try again."
    ) -> None:
        super().__init__(message=message, status_code=504, error_code="upstream_timeout")


class ExternalServiceError(ApplicationError):
    """Raised when upstream AI service returns an unexpected or invalid error."""

    def __init__(
        self, message: str = "AI service is temporarily unavailable. Please try again."
    ) -> None:
        super().__init__(message=message, status_code=502, error_code="upstream_error")


class VectorStoreError(ApplicationError):
    """Raised when the local vector database fails or is not initialized."""

    def __init__(
        self, message: str = "Vector database is unavailable or unindexed."
    ) -> None:
        super().__init__(message=message, status_code=503, error_code="vector_store_error")


def register_exception_handlers(app: FastAPI) -> None:
    @app.exception_handler(ApplicationError)
    async def handle_application_error(
        _request: Request, exc: ApplicationError
    ) -> JSONResponse:
        return JSONResponse(
            status_code=exc.status_code,
            content={"error": {"code": exc.error_code, "message": exc.message}},
        )
