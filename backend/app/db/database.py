"""SQLite database initialization and connection management for Outpost.

Creates the `cases` and `clinicians` tables matching the mobile Drift schema
plus server-side clinician review columns (`clinician_decision`,
`clinician_note`, `reviewed_at`).
"""

from __future__ import annotations

import hashlib
import os
import sqlite3
from collections.abc import Generator
from pathlib import Path

from dotenv import load_dotenv

# Load environment variables from backend/.env if present (never committed).
load_dotenv()

DEFAULT_DB_PATH = str(Path(__file__).resolve().parents[2] / "outpost.db")


def get_db_path() -> str:
    """Returns the configured SQLite database file path."""
    return os.getenv("OUTPOST_DB_PATH", DEFAULT_DB_PATH)


def _hash_password(password: str, salt: str) -> str:
    """Hashes a clinician password with PBKDF2-HMAC-SHA256."""
    derived = hashlib.pbkdf2_hmac(
        "sha256",
        password.encode("utf-8"),
        salt.encode("utf-8"),
        100_000,
    )
    return f"{salt}${derived.hex()}"


def open_connection(db_path: str | None = None) -> sqlite3.Connection:
    """Opens a SQLite connection with row dictionary access enabled."""
    resolved = db_path or get_db_path()
    conn = sqlite3.connect(resolved, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")
    return conn


def init_db(db_path: str | None = None) -> None:
    """Creates tables if missing and seeds the demo clinician account."""
    conn = open_connection(db_path)
    try:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS cases (
                id TEXT PRIMARY KEY,
                created_at TEXT NOT NULL,
                for_whom TEXT NOT NULL,
                symptoms_json TEXT NOT NULL,
                answers_json TEXT NOT NULL,
                red_flags_json TEXT NOT NULL,
                level TEXT NOT NULL,
                reason TEXT NOT NULL,
                citation TEXT NOT NULL,
                needs_review INTEGER NOT NULL DEFAULT 0,
                sync_status TEXT NOT NULL DEFAULT 'synced',
                clinician_decision TEXT,
                clinician_note TEXT,
                reviewed_at TEXT
            );

            CREATE INDEX IF NOT EXISTS idx_cases_needs_review
                ON cases (needs_review, created_at DESC);

            CREATE TABLE IF NOT EXISTS clinicians (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                email TEXT NOT NULL UNIQUE,
                name TEXT NOT NULL,
                password_hash TEXT NOT NULL,
                created_at TEXT NOT NULL DEFAULT (datetime('now'))
            );
            """
        )

        # Seed one demo clinician account from environment variables for Phase 4.
        demo_email = os.getenv("DEMO_CLINICIAN_EMAIL", "clinician@outpost.local")
        demo_password = os.getenv("DEMO_CLINICIAN_PASSWORD", "demo-clinician-password")
        demo_name = os.getenv("DEMO_CLINICIAN_NAME", "Dr. Ayesha Rahman")

        existing = conn.execute(
            "SELECT id FROM clinicians WHERE email = ?",
            (demo_email,),
        ).fetchone()
        if existing is None:
            password_hash = _hash_password(demo_password, salt=demo_email)
            conn.execute(
                """
                INSERT INTO clinicians (email, name, password_hash)
                VALUES (?, ?, ?)
                """,
                (demo_email, demo_name, password_hash),
            )

        conn.commit()
    finally:
        conn.close()


def get_db() -> Generator[sqlite3.Connection, None, None]:
    """FastAPI dependency yielding a SQLite connection per request."""
    conn = open_connection()
    try:
        yield conn
    finally:
        conn.close()
