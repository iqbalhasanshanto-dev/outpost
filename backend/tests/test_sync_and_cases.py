"""Integration tests for `/sync` and `/cases` endpoints using FastAPI TestClient."""

from __future__ import annotations

import sqlite3
from collections.abc import Generator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.db.database import get_db, init_db, open_connection
from app.main import create_app


@pytest.fixture()
def client(tmp_path: Path) -> Generator[TestClient, None, None]:
    """Provides a TestClient backed by an isolated temporary SQLite database."""
    db_file = str(tmp_path / "test_outpost.db")
    init_db(db_file)

    app = create_app()

    def override_get_db() -> Generator[sqlite3.Connection, None, None]:
        conn = open_connection(db_file)
        try:
            yield conn
        finally:
            conn.close()

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as test_client:
        yield test_client


def _sample_case(
    case_id: str,
    *,
    level: str = "seeClinicianToday",
    needs_review: bool = True,
) -> dict[str, object]:
    """Builds a valid mobile sync case payload."""
    return {
        "id": case_id,
        "created_at": "2026-12-08T12:00:00Z",
        "for_whom": "child",
        "symptoms_json": '["fever", "cough"]',
        "answers_json": '{"duration": "3+ days", "severity": "moderate", "dangerSigns": []}',
        "red_flags_json": "[]",
        "level": level,
        "reason": "Persistent fever and cough in child.",
        "citation": "WHO IMCI Chart Booklet — Cough or Difficult Breathing",
        "needs_review": needs_review,
    }


def test_health_endpoint(client: TestClient) -> None:
    """Verifies `/health` returns 200 ok."""
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"status": "ok"}


def test_idempotent_sync_and_no_duplicates(client: TestClient) -> None:
    """Submitting the same case ID twice upserts without creating duplicates."""
    payload = {"cases": [_sample_case("case-101")]}

    first = client.post("/sync", json=payload)
    assert first.status_code == 200
    assert first.json()["synced_ids"] == ["case-101"]
    assert first.json()["decisions"] == []

    # Re-sync same case ID
    second = client.post("/sync", json=payload)
    assert second.status_code == 200
    assert second.json()["synced_ids"] == ["case-101"]

    listed = client.get("/cases")
    assert listed.status_code == 200
    assert len(listed.json()) == 1


def test_flagged_queue_filtering(client: TestClient) -> None:
    """Verifies `GET /cases?needs_review=true` and `level` filtering."""
    client.post(
        "/sync",
        json={
            "cases": [
                _sample_case("case-flag", level="seeClinicianToday", needs_review=True),
                _sample_case("case-home", level="homeCare", needs_review=False),
                _sample_case("case-emerg", level="emergency", needs_review=True),
            ]
        },
    )

    flagged = client.get("/cases", params={"needs_review": "true"})
    assert flagged.status_code == 200
    flagged_ids = {item["id"] for item in flagged.json()}
    assert flagged_ids == {"case-flag", "case-emerg"}

    emerg_only = client.get("/cases", params={"level": "emergency"})
    assert emerg_only.status_code == 200
    assert [item["id"] for item in emerg_only.json()] == ["case-emerg"]


def test_clinician_override_round_trip(client: TestClient) -> None:
    """Verifies clinician override persists and syncs back on next `/sync`."""
    client.post(
        "/sync",
        json={"cases": [_sample_case("case-rev-1", level="seeClinicianToday", needs_review=True)]},
    )

    # Override urgency to emergency with a clinical note
    review_res = client.patch(
        "/cases/case-rev-1/review",
        json={
            "decision": "overridden",
            "new_level": "emergency",
            "note": "Escalated due to persistent high fever in infant.",
        },
    )
    assert review_res.status_code == 200
    reviewed = review_res.json()
    assert reviewed["level"] == "emergency"
    assert reviewed["clinician_decision"] == "overridden"
    assert reviewed["needs_review"] is False
    assert reviewed["reviewed_at"] is not None

    # Mobile polls /sync with synced_case_ids and receives the clinician decision
    sync_pull = client.post(
        "/sync",
        json={"cases": [], "synced_case_ids": ["case-rev-1"]},
    )
    assert sync_pull.status_code == 200
    decisions = sync_pull.json()["decisions"]
    assert len(decisions) == 1
    assert decisions[0]["case_id"] == "case-rev-1"
    assert decisions[0]["level"] == "emergency"
    assert decisions[0]["clinician_decision"] == "overridden"
    assert "persistent high fever" in decisions[0]["clinician_note"]
