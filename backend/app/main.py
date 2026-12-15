"""FastAPI application entry point for Outpost backend."""

from __future__ import annotations

import os
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Callable

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import Response

from app.db.database import init_db
from app.rate_limit import RateLimitMiddleware, SlidingWindowRateLimiter
from app.routers import auth, cases, eval as eval_router, explain, sync, transcribe


def _is_dev_or_test_env() -> bool:
    env = os.getenv("OUTPOST_ENV", "development").strip().lower()
    return env in {"development", "dev", "test", "testing"}


class SecurityHeadersMiddleware(BaseHTTPMiddleware):
    """Attaches defensive HTTP security headers to every API response."""

    async def dispatch(
        self, request: Request, call_next: Callable[[Request], Response]
    ) -> Response:
        response = await call_next(request)  # type: ignore[misc]
        response.headers.setdefault("X-Content-Type-Options", "nosniff")
        response.headers.setdefault("X-Frame-Options", "DENY")
        response.headers.setdefault(
            "Referrer-Policy", "strict-origin-when-cross-origin"
        )
        response.headers.setdefault(
            "Permissions-Policy", "camera=(), microphone=(), geolocation=()"
        )
        response.headers.setdefault("Cache-Control", "no-store")
        return response


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    """Initializes SQLite schema and demo clinician account on startup."""
    init_db()
    yield


def create_app() -> FastAPI:
    """Constructs and configures the Outpost FastAPI application."""
    is_dev = _is_dev_or_test_env()
    application = FastAPI(
        title="Outpost Triage Backend",
        version="0.1.0",
        debug=False,
        docs_url="/docs" if is_dev else None,
        redoc_url="/redoc" if is_dev else None,
        openapi_url="/openapi.json" if is_dev else None,
        lifespan=lifespan,
    )

    cors_raw = os.getenv("CORS_ORIGINS", "http://localhost:3000")
    allow_origins = [
        origin.strip()
        for origin in cors_raw.split(",")
        if origin.strip() and origin.strip() != "*"
    ]

    application.add_middleware(
        CORSMiddleware,
        allow_origins=allow_origins,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PATCH", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "X-Device-Token"],
    )
    application.add_middleware(SecurityHeadersMiddleware)

    limiter = SlidingWindowRateLimiter()
    application.state.rate_limiter = limiter
    application.add_middleware(RateLimitMiddleware, limiter=limiter)

    @application.get("/health", tags=["health"])
    def health_check() -> dict[str, str]:
        """Lightweight liveness check endpoint."""
        return {"status": "ok"}

    application.include_router(auth.router)
    application.include_router(sync.router)
    application.include_router(cases.router)
    application.include_router(eval_router.router)
    application.include_router(explain.router)
    application.include_router(transcribe.router)
    return application


app = create_app()
