"""FastAPI application entry point."""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1.router import api_router
from app.core.config import get_settings
from app.core.exceptions import register_exception_handlers
from app.core.lifespan import lifespan
from app.core.logging import configure_logging
from app.core.middleware import ChatRateLimitMiddleware, RequestLoggingMiddleware

settings = get_settings()
configure_logging()

app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description="UzLex AI backend API",
    openapi_url=None if settings.app_env.lower() == "production" else "/openapi.json",
    docs_url=None if settings.app_env.lower() == "production" else "/docs",
    redoc_url=None if settings.app_env.lower() == "production" else "/redoc",
    lifespan=lifespan,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["*"],
)
app.add_middleware(RequestLoggingMiddleware)
app.add_middleware(
    ChatRateLimitMiddleware,
    chat_path=f"{settings.api_v1_prefix}/chat",
    max_requests=settings.rate_limit_chat_per_minute,
)
register_exception_handlers(app)
app.include_router(api_router, prefix=settings.api_v1_prefix)
