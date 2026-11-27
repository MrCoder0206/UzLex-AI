"""Environment-based application configuration."""

from functools import lru_cache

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

    @property
    def cors_origins(self) -> list[str]:
        return [origin.strip() for origin in self.allowed_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
