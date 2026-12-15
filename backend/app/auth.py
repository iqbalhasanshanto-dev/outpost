"""Clinician authentication and signed bearer token verification for Outpost.

Patients never log in on mobile; only clinicians accessing `/cases` and `/eval`
authenticate via `POST /auth/login` and send `Authorization: Bearer <token>`.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import logging
import os
import sqlite3
import time
from typing import Any, Optional

from fastapi import Depends, Header, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.db.database import get_db

logger = logging.getLogger(__name__)

_bearer_scheme = HTTPBearer(auto_error=False)
_TOKEN_TTL_SECONDS = 60 * 60 * 24  # 24 hours
_MIN_DEVICE_TOKEN_LEN = 32
_DEV_FALLBACK_SECRET = "outpost-dev-secret-local-only"
_warned_dev_secret = False


def _is_dev_or_test_env() -> bool:
    env = os.getenv("OUTPOST_ENV", "development").strip().lower()
    return env in {"development", "dev", "test", "testing"}


def _get_secret_key() -> bytes:
    """Returns the HMAC signing secret from `AUTH_SECRET_KEY`.

    Fails fast outside development/test environments if `AUTH_SECRET_KEY` is
    unset so production deployments never sign tokens with a known string.
    """
    global _warned_dev_secret
    raw = os.getenv("AUTH_SECRET_KEY", "").strip()
    if raw:
        return raw.encode("utf-8")
    if not _is_dev_or_test_env():
        raise RuntimeError(
            "AUTH_SECRET_KEY must be set when OUTPOST_ENV is not development/test."
        )
    if not _warned_dev_secret:
        logger.warning(
            "AUTH_SECRET_KEY is not set; using local development fallback secret."
        )
        _warned_dev_secret = True
    return _DEV_FALLBACK_SECRET.encode("utf-8")


def verify_password(password: str, stored_hash: str) -> bool:
    """Verifies a plaintext password against a PBKDF2-SHA256 hash.

    Supports both the current OWASP format
    (`pbkdf2_sha256$<iterations>$<random_salt>$<hex>`) and legacy
    `salt$hex` (100,000 iterations) hashes.
    """
    parts = stored_hash.split("$")
    if len(parts) == 4 and parts[0] == "pbkdf2_sha256":
        try:
            iterations = int(parts[1])
        except ValueError:
            return False
        salt, expected_hex = parts[2], parts[3]
        derived = hashlib.pbkdf2_hmac(
            "sha256",
            password.encode("utf-8"),
            salt.encode("utf-8"),
            iterations,
        ).hex()
        return hmac.compare_digest(derived, expected_hex)

    if len(parts) == 2:
        salt, expected_hex = parts
        derived = hashlib.pbkdf2_hmac(
            "sha256",
            password.encode("utf-8"),
            salt.encode("utf-8"),
            100_000,
        ).hex()
        return hmac.compare_digest(derived, expected_hex)

    return False


def create_access_token(*, email: str, name: str) -> str:
    """Creates an HMAC-SHA256 signed token with expiration."""
    payload = {
        "sub": email,
        "name": name,
        "exp": int(time.time()) + _TOKEN_TTL_SECONDS,
    }
    payload_bytes = json.dumps(payload, separators=(",", ":")).encode("utf-8")
    payload_b64 = base64.urlsafe_b64encode(payload_bytes).decode("ascii").rstrip("=")
    sig = hmac.new(_get_secret_key(), payload_b64.encode("ascii"), hashlib.sha256).digest()
    sig_b64 = base64.urlsafe_b64encode(sig).decode("ascii").rstrip("=")
    return f"{payload_b64}.{sig_b64}"


def verify_access_token(token: str) -> dict[str, Any]:
    """Verifies signature and expiration of a signed bearer token."""
    parts = token.split(".")
    if len(parts) != 2:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication token.",
        )

    payload_b64, sig_b64 = parts
    expected_sig = hmac.new(
        _get_secret_key(), payload_b64.encode("ascii"), hashlib.sha256
    ).digest()
    expected_sig_b64 = base64.urlsafe_b64encode(expected_sig).decode("ascii").rstrip("=")
    if not hmac.compare_digest(sig_b64, expected_sig_b64):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication token signature.",
        )

    padding = "=" * (-len(payload_b64) % 4)
    try:
        payload = json.loads(base64.urlsafe_b64decode(payload_b64 + padding).decode("utf-8"))
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Malformed authentication token.",
        ) from exc

    exp = payload.get("exp")
    if not isinstance(exp, int) or exp < int(time.time()):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication token has expired.",
        )
    return payload


def authenticate_clinician(
    db: sqlite3.Connection, *, email: str, password: str
) -> dict[str, str]:
    """Validates clinician email/password against the SQLite `clinicians` table."""
    normalized_email = email.strip().lower()
    row = db.execute(
        "SELECT email, name, password_hash FROM clinicians WHERE lower(email) = ?",
        (normalized_email,),
    ).fetchone()
    if row is None or not verify_password(password, row["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid clinician email or password.",
        )
    token = create_access_token(email=row["email"], name=row["name"])
    return {
        "token": token,
        "email": row["email"],
        "name": row["name"],
    }


def require_clinician(
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(_bearer_scheme),
    db: sqlite3.Connection = Depends(get_db),
) -> dict[str, str]:
    """FastAPI dependency enforcing a valid clinician Bearer token."""
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Clinician authentication required.",
        )

    payload = verify_access_token(credentials.credentials)
    email = str(payload.get("sub", "")).strip().lower()
    row = db.execute(
        "SELECT email, name FROM clinicians WHERE lower(email) = ?",
        (email,),
    ).fetchone()
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Clinician account not found.",
        )
    return {"email": row["email"], "name": row["name"]}


def hash_device_token(token: str) -> str:
    """Computes the SHA-256 hex digest of a raw device sync token."""
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def require_device_token(
    x_device_token: Optional[str] = Header(default=None, alias="X-Device-Token"),
) -> str:
    """Enforces a valid `X-Device-Token` header (>= 32 chars) and returns its SHA-256 hash."""
    cleaned = (x_device_token or "").strip()
    if len(cleaned) < _MIN_DEVICE_TOKEN_LEN:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing or invalid X-Device-Token header (minimum 32 characters).",
        )
    return hash_device_token(cleaned)


def require_device_or_clinician(
    x_device_token: Optional[str] = Header(default=None, alias="X-Device-Token"),
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(_bearer_scheme),
    db: sqlite3.Connection = Depends(get_db),
) -> dict[str, str]:
    """Allows either a valid `X-Device-Token` (>= 32 chars) or a valid clinician Bearer token."""
    cleaned = (x_device_token or "").strip()
    if len(cleaned) >= _MIN_DEVICE_TOKEN_LEN:
        return {"role": "device", "device_token_hash": hash_device_token(cleaned)}

    if credentials is not None and credentials.scheme.lower() == "bearer":
        clinician = require_clinician(credentials=credentials, db=db)
        return {"role": "clinician", **clinician}

    raise HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Authentication required: provide X-Device-Token or clinician Bearer token.",
    )
