"""Pydantic request and response schemas for Outpost sync and case review APIs."""

from __future__ import annotations

import sqlite3
from typing import Literal, Optional

from pydantic import BaseModel, Field, model_validator

TriageLevelLiteral = Literal["emergency", "seeClinicianToday", "homeCare"]
ForWhomLiteral = Literal["myself", "child", "pregnant"]
ClinicianDecisionLiteral = Literal["confirmed", "overridden"]


class SyncCaseIn(BaseModel):
    """Single triage case payload uploaded from the offline Flutter app."""

    id: str = Field(..., min_length=1, description="UUID v4 generated on mobile.")
    created_at: str = Field(..., min_length=1, description="ISO-8601 UTC timestamp.")
    for_whom: ForWhomLiteral
    symptoms_json: str = Field(..., min_length=2)
    answers_json: str = Field(..., min_length=2)
    red_flags_json: str = Field(..., min_length=2)
    level: TriageLevelLiteral
    reason: str = Field(..., min_length=1)
    citation: str = Field(..., min_length=1)
    needs_review: bool = False


class SyncRequest(BaseModel):
    """Batch sync payload containing pending cases and already-synced IDs to poll."""

    cases: list[SyncCaseIn] = Field(default_factory=list)
    synced_case_ids: list[str] = Field(default_factory=list)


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

    @classmethod
    def from_row(cls, row: sqlite3.Row) -> CaseOut:
        """Converts a SQLite row into a [CaseOut] model."""
        row_keys = set(row.keys())
        orig = row["original_level"] if "original_level" in row_keys else None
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
        )


class CaseReviewIn(BaseModel):
    """Clinician confirm or override payload for `PATCH /cases/{id}/review`."""

    decision: ClinicianDecisionLiteral
    new_level: Optional[TriageLevelLiteral] = None
    note: Optional[str] = None

    @model_validator(mode="after")
    def validate_override_level(self) -> CaseReviewIn:
        """Requires `new_level` whenever the clinician overrides urgency."""
        if self.decision == "overridden" and self.new_level is None:
            raise ValueError("new_level is required when decision is 'overridden'.")
        return self
