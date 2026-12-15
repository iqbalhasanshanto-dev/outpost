"""Store-and-forward `/sync` router for offline mobile case uploads."""

from __future__ import annotations

import sqlite3

from fastapi import APIRouter, Depends

from app.auth import require_device_token
from app.db.database import get_db
from app.schemas import ClinicianDecisionOut, SyncRequest, SyncResponse

router = APIRouter(tags=["sync"])


@router.post("/sync", response_model=SyncResponse)
def sync_cases(
    payload: SyncRequest,
    device_token_hash: str = Depends(require_device_token),
    db: sqlite3.Connection = Depends(get_db),
) -> SyncResponse:
    """Idempotently upserts pending mobile cases and returns clinician reviews.

    Requires `X-Device-Token` (minimum 32 characters). Prevents cross-device
    case poisoning on `case.id` collisions and scopes returned clinician
    decisions strictly to the calling device's `device_token_hash`.
    """
    synced_ids: list[str] = []

    for item in payload.cases:
        existing = db.execute(
            "SELECT device_token_hash FROM cases WHERE id = ?",
            (item.id,),
        ).fetchone()
        if (
            existing is not None
            and existing["device_token_hash"] is not None
            and existing["device_token_hash"] != device_token_hash
        ):
            # Reject cross-device overwrite attempt without leaking case existence.
            continue

        db.execute(
            """
            INSERT INTO cases (
                id,
                created_at,
                for_whom,
                symptoms_json,
                answers_json,
                red_flags_json,
                original_level,
                level,
                reason,
                citation,
                needs_review,
                sync_status,
                device_token_hash
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'synced', ?)
            ON CONFLICT(id) DO UPDATE SET
                created_at = excluded.created_at,
                for_whom = excluded.for_whom,
                symptoms_json = excluded.symptoms_json,
                answers_json = excluded.answers_json,
                red_flags_json = excluded.red_flags_json,
                reason = excluded.reason,
                citation = excluded.citation,
                original_level = COALESCE(cases.original_level, excluded.original_level),
                level = CASE
                    WHEN cases.clinician_decision IS NULL THEN excluded.level
                    ELSE cases.level
                END,
                needs_review = CASE
                    WHEN cases.clinician_decision IS NULL THEN excluded.needs_review
                    ELSE cases.needs_review
                END,
                sync_status = 'synced',
                device_token_hash = COALESCE(cases.device_token_hash, excluded.device_token_hash)
            WHERE cases.device_token_hash IS NULL
               OR cases.device_token_hash = excluded.device_token_hash
            """,
            (
                item.id,
                item.created_at,
                item.for_whom,
                item.symptoms_json,
                item.answers_json,
                item.red_flags_json,
                item.level,
                item.level,
                item.reason,
                item.citation,
                1 if item.needs_review else 0,
                device_token_hash,
            ),
        )
        synced_ids.append(item.id)

    db.commit()

    # Pull updated clinician decisions strictly owned by this device.
    lookup_ids = list(dict.fromkeys([*synced_ids, *payload.synced_case_ids]))
    decisions: list[ClinicianDecisionOut] = []

    if lookup_ids:
        placeholders = ",".join("?" for _ in lookup_ids)
        rows = db.execute(
            f"""
            SELECT id, level, clinician_decision, clinician_note, reviewed_at
            FROM cases
            WHERE id IN ({placeholders})
              AND device_token_hash = ?
              AND clinician_decision IS NOT NULL
            """,
            [*lookup_ids, device_token_hash],
        ).fetchall()

        decisions = [
            ClinicianDecisionOut(
                case_id=row["id"],
                level=row["level"],
                clinician_decision=row["clinician_decision"],
                clinician_note=row["clinician_note"],
                reviewed_at=row["reviewed_at"],
            )
            for row in rows
        ]

    return SyncResponse(synced_ids=synced_ids, decisions=decisions)
