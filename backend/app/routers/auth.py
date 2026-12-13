"""Clinician authentication router (`POST /auth/login`)."""

from __future__ import annotations

import sqlite3

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.auth import authenticate_clinician
from app.db.database import get_db

router = APIRouter(prefix="/auth", tags=["auth"])


class LoginRequest(BaseModel):
    """Clinician login credentials payload."""

    email: str = Field(..., min_length=3)
    password: str = Field(..., min_length=1)


class LoginResponse(BaseModel):
    """Authenticated clinician session token and profile."""

    token: str
    email: str
    name: str


@router.post("/login", response_model=LoginResponse)
def login_clinician(
    payload: LoginRequest,
    db: sqlite3.Connection = Depends(get_db),
) -> LoginResponse:
    """Authenticates a clinician against the SQLite `clinicians` table."""
    session = authenticate_clinician(
        db,
        email=payload.email,
        password=payload.password,
    )
    return LoginResponse(**session)
