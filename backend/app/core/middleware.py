"""Production middleware: request logging and sliding-window rate limiting."""

from __future__ import annotations

import logging
import time
from collections import defaultdict, deque
from threading import Lock

from fastapi import Request
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint
from starlette.responses import Response
from starlette.types import ASGIApp

logger = logging.getLogger(__name__)


def _extract_client_ip(request: Request) -> str:
    # Trust the ASGI server's peer address. Raw X-Forwarded-For headers are
    # client-controlled unless a trusted-proxy chain is configured explicitly.
    if request.client and request.client.host:
        return request.client.host
    return "unknown"


class RequestLoggingMiddleware(BaseHTTPMiddleware):
    """Log every HTTP request with method, path, status code, and latency."""

    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        start = time.perf_counter()
        response = await call_next(request)
        duration_ms = (time.perf_counter() - start) * 1000.0
        logger.info(
            "%s %s -> %d (%.1fms)",
            request.method,
            request.url.path,
            response.status_code,
            duration_ms,
        )
        return response


class ChatRateLimitMiddleware(BaseHTTPMiddleware):
    """In-memory sliding-window rate limiter per client IP for chat requests."""

    def __init__(
        self,
        app: ASGIApp,
        *,
        chat_path: str,
        max_requests: int = 30,
        window_seconds: int = 60,
    ) -> None:
        super().__init__(app)
        self.chat_path = chat_path
        self.max_requests = max_requests
        self.window_seconds = window_seconds
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = Lock()

    def reset(self) -> None:
        """Clear recorded request timestamps (useful in tests)."""
        with self._lock:
            self._hits.clear()

    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        if (
            self.max_requests <= 0
            or request.method != "POST"
            or request.url.path != self.chat_path
        ):
            return await call_next(request)

        client_ip = _extract_client_ip(request)
        now = time.monotonic()
        cutoff = now - self.window_seconds

        with self._lock:
            bucket = self._hits[client_ip]
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()
            if len(bucket) >= self.max_requests:
                logger.warning("Rate limit exceeded for client=%s", client_ip)
                return JSONResponse(
                    status_code=429,
                    content={
                        "error": {
                            "code": "rate_limit_exceeded",
                            "message": (
                                "Too many requests. Please wait a moment and try again."
                            ),
                        }
                    },
                )
            bucket.append(now)

        return await call_next(request)
