"""Pydantic request and response schemas for Outpost sync and case review APIs."""

from __future__ import annotations

import re
import sqlite3
from typing import Literal, Optional

from pydantic import BaseModel, Field, field_validator, model_validator

TriageLevelLiteral = Literal["emergency", "seeClinicianToday", "homeCare"]
ForWhomLiteral = Literal["myself", "child", "pregnant"]
ClinicianDecisionLiteral = Literal["confirmed", "overridden"]

_HTML_TAG_RE = re.compile(r"<[^>]*>")
_CONTROL_CHAR_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")


def sanitize_plain_text(value: str) -> str:
    """Strips HTML tags and unsafe control characters to prevent stored XSS."""
    cleaned = _CONTROL_CHAR_RE.sub("", value)
    cleaned = _HTML_TAG_RE.sub("", cleaned)
    return cleaned.strip()


class SyncCaseIn(BaseModel):
    """Single triage case payload uploaded from the offline Flutter app."""

    id: str = Field(..., min_length=1, max_length=128, description="UUID v4 generated on mobile.")
    created_at: str = Field(..., min_length=1, max_length=64, description="ISO-8601 UTC timestamp.")
    for_whom: ForWhomLiteral
    symptoms_json: str = Field(..., min_length=2, max_length=4096)
    answers_json: str = Field(..., min_length=2, max_length=8192)
    red_flags_json: str = Field(..., min_length=2, max_length=4096)
    level: TriageLevelLiteral
    reason: str = Field(..., min_length=1, max_length=2000)
    citation: str = Field(..., min_length=1, max_length=500)
    needs_review: bool = False

    @field_validator("reason", "citation")
    @classmethod
    def _sanitize_text_fields(cls, value: str) -> str:
        cleaned = sanitize_plain_text(value)
        if not cleaned:
            raise ValueError("Field cannot be empty after sanitization.")
        return cleaned


class SyncRequest(BaseModel):
    """Batch sync payload containing pending cases and already-synced IDs to poll."""

    cases: list[SyncCaseIn] = Field(default_factory=list, max_length=100)
    synced_case_ids: list[str] = Field(default_factory=list, max_length=200)


class ClinicianDecisionOut(BaseModel):
    """Clinician review update returned to the mobile app during sync."""

    case_id: str
    level: TriageLevelLiteral
    clinician_decision: str
    clinician_note: Optional[str] = None
    reviewed_at: Optional[str] = None


class SyncResponse(BaseModel):
    """Result of a `/sync` batch operation."""

    synced_ids: list[str]
    decisions: list[ClinicianDecisionOut]


class CaseOut(BaseModel):
    """Full triage case representation for the clinician dashboard."""

    id: str
    created_at: str
    for_whom: str
    symptoms_json: str
    answers_json: str
    red_flags_json: str
    original_level: Optional[str] = None
    level: str
    reason: str
    citation: str
    needs_review: bool
    sync_status: str
    clinician_decision: Optional[str] = None
    clinician_note: Optional[str] = None
    reviewed_at: Optional[str] = None
    reviewed_by: Optional[str] = None

    @classmethod
    def from_row(cls, row: sqlite3.Row) -> CaseOut:
        """Converts a SQLite row into a [CaseOut] model."""
        row_keys = set(row.keys())
        orig = row["original_level"] if "original_level" in row_keys else None
        reviewed_by = row["reviewed_by"] if "reviewed_by" in row_keys else None
        return cls(
            id=row["id"],
            created_at=row["created_at"],
            for_whom=row["for_whom"],
            symptoms_json=row["symptoms_json"],
            answers_json=row["answers_json"],
            red_flags_json=row["red_flags_json"],
            original_level=orig or row["level"],
            level=row["level"],
            reason=row["reason"],
            citation=row["citation"],
            needs_review=bool(row["needs_review"]),
            sync_status=row["sync_status"],
            clinician_decision=row["clinician_decision"],
            clinician_note=row["clinician_note"],
            reviewed_at=row["reviewed_at"],
            reviewed_by=reviewed_by,
        )


class CaseReviewIn(BaseModel):
    """Clinician confirm or override payload for `PATCH /cases/{id}/review`."""

    decision: ClinicianDecisionLiteral
    new_level: Optional[TriageLevelLiteral] = None
    note: Optional[str] = Field(default=None, max_length=2000)

    @field_validator("note")
    @classmethod
    def _sanitize_note(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return None
        cleaned = sanitize_plain_text(value)
        return cleaned or None

    @model_validator(mode="after")
    def validate_override_level(self) -> CaseReviewIn:
        """Requires `new_level` whenever the clinician overrides urgency."""
        if self.decision == "overridden" and self.new_level is None:
            raise ValueError("new_level is required when decision is 'overridden'.")
        return self
