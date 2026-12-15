"""Clinician `/cases` router for listing, inspecting, and reviewing triage cases."""

from __future__ import annotations

import sqlite3
from datetime import datetime, timezone
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query

from app.auth import require_clinician
from app.db.database import get_db
from app.schemas import CaseOut, CaseReviewIn, TriageLevelLiteral

router = APIRouter(prefix="/cases", tags=["cases"])


@router.get("", response_model=list[CaseOut])
def list_cases(
    needs_review: Optional[bool] = Query(default=None),
    level: Optional[TriageLevelLiteral] = Query(default=None),
    _clinician: dict[str, str] = Depends(require_clinician),
    db: sqlite3.Connection = Depends(get_db),
) -> list[CaseOut]:
    """Lists synced triage cases, optionally filtered by `needs_review` or `level`."""
    clauses: list[str] = []
    params: list[object] = []

    if needs_review is not None:
        clauses.append("needs_review = ?")
        params.append(1 if needs_review else 0)

    if level is not None:
        clauses.append("level = ?")
        params.append(level)

    where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""
    rows = db.execute(
        f"""
        SELECT * FROM cases
        {where_sql}
        ORDER BY created_at DESC
        """,
        params,
    ).fetchall()

    return [CaseOut.from_row(row) for row in rows]


@router.get("/{case_id}", response_model=CaseOut)
def get_case(
    case_id: str,
    _clinician: dict[str, str] = Depends(require_clinician),
    db: sqlite3.Connection = Depends(get_db),
) -> CaseOut:
    """Returns a single triage case by ID or 404 if not found."""
    row = db.execute("SELECT * FROM cases WHERE id = ?", (case_id,)).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail=f"Case '{case_id}' not found.")
    return CaseOut.from_row(row)


@router.patch("/{case_id}/review", response_model=CaseOut)
def review_case(
    case_id: str,
    payload: CaseReviewIn,
    clinician: dict[str, str] = Depends(require_clinician),
    db: sqlite3.Connection = Depends(get_db),
) -> CaseOut:
    """Records a clinician Confirm or Override decision, note, and reviewer email."""
    existing = db.execute("SELECT * FROM cases WHERE id = ?", (case_id,)).fetchone()
    if existing is None:
        raise HTTPException(status_code=404, detail=f"Case '{case_id}' not found.")

    updated_level = (
        payload.new_level
        if payload.decision == "overridden" and payload.new_level is not None
        else existing["level"]
    )
    reviewed_at = datetime.now(timezone.utc).isoformat()
    cleaned_note = payload.note.strip() if payload.note else None

    db.execute(
        """
        UPDATE cases
        SET original_level = COALESCE(original_level, level),
            level = ?,
            clinician_decision = ?,
            clinician_note = ?,
            reviewed_at = ?,
            reviewed_by = ?,
            needs_review = 0
        WHERE id = ?
        """,
        (
            updated_level,
            payload.decision,
            cleaned_note,
            reviewed_at,
            clinician["email"],
            case_id,
        ),
    )
    db.commit()

    updated_row = db.execute("SELECT * FROM cases WHERE id = ?", (case_id,)).fetchone()
    assert updated_row is not None
    return CaseOut.from_row(updated_row)
