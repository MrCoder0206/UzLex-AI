"""Health response schema."""

from typing import Literal

from pydantic import BaseModel


class HealthResponse(BaseModel):
    status: Literal["ok"]
    service: str
    version: str


class ReadinessResponse(BaseModel):
    """Dependency readiness for traffic routers and deployment probes."""

    status: Literal["ready", "not_ready"]
    service: str
    version: str
    components: dict[str, bool]
    article_count: int
