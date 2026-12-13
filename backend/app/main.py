"""FastAPI application entry point for Outpost backend."""

from __future__ import annotations

import os
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.db.database import init_db
from app.routers import auth, cases, eval as eval_router, explain, sync, transcribe


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    """Initializes SQLite schema and demo clinician account on startup."""
    init_db()
    yield


def create_app() -> FastAPI:
    """Constructs and configures the Outpost FastAPI application."""
    application = FastAPI(
        title="Outpost Triage Backend",
        version="0.1.0",
        lifespan=lifespan,
    )

    cors_raw = os.getenv("CORS_ORIGINS", "http://localhost:3000")
    allow_origins = [
        origin.strip() for origin in cors_raw.split(",") if origin.strip()
    ]

    application.add_middleware(
        CORSMiddleware,
        allow_origins=allow_origins,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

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
