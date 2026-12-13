"""Environment-based application configuration."""

from functools import lru_cache
from urllib.parse import urlparse

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_env: str = "development"
    app_name: str = "UzLex AI API"
    app_version: str = "1.0.0"
    api_v1_prefix: str = "/api/v1"
    allowed_origins: str = "http://localhost,http://127.0.0.1"
    gemini_api_key: str = ""
    gemini_model: str = "gemini-3.5-flash-lite"
    gemini_embedding_model: str = "gemini-embedding-001"
    gemini_embedding_dimensions: int = 768
    gemini_embedding_batch_size: int = 50
    gemini_timeout_seconds: int = 30
    chroma_persist_dir: str = "data/chroma"
    chroma_collection_name: str = "constitution_articles"
    rag_top_k: int = 5
    rag_relevance_threshold: float = 0.18
    hybrid_bm25_top_k: int = 5
    hybrid_dense_top_k: int = 5
    hybrid_rrf_k: int = 60
    dense_min_similarity: float = 0.62
    max_question_length: int = 2000
    rate_limit_chat_per_minute: int = 30

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    @model_validator(mode="after")
    def validate_runtime_settings(self) -> "Settings":
        if self.app_env.lower() == "production":
            if not self.gemini_api_key.strip():
                raise ValueError("GEMINI_API_KEY is required in production")
            if not self.cors_origins or "*" in self.cors_origins:
                raise ValueError(
                    "Production ALLOWED_ORIGINS must list explicit trusted origins"
                )
            for origin in self.cors_origins:
                parsed = urlparse(origin)
                if (
                    parsed.scheme != "https"
                    or not parsed.netloc
                    or parsed.username
                    or parsed.password
                    or parsed.path
                    or parsed.query
                    or parsed.fragment
                ):
                    raise ValueError(
                        "Production ALLOWED_ORIGINS must contain HTTPS origins "
                        "without paths, queries, or fragments"
                    )
        if self.rate_limit_chat_per_minute < 0:
            raise ValueError("RATE_LIMIT_CHAT_PER_MINUTE cannot be negative")
        if self.max_question_length < 1:
            raise ValueError("MAX_QUESTION_LENGTH must be positive")
        return self

    @property
    def cors_origins(self) -> list[str]:
        return [origin.strip() for origin in self.allowed_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
