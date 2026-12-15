"""Security regression tests for Outpost FastAPI backend."""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from app.auth import verify_password
from app.db.database import hash_password, init_db
from app.main import create_app


def test_security_headers_present(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "sec.db"))
    app = create_app()
    with TestClient(app) as client:
        res = client.get("/health")
    assert res.status_code == 200
    assert res.headers["x-content-type-options"] == "nosniff"
    assert res.headers["x-frame-options"] == "DENY"
    assert res.headers["referrer-policy"] == "strict-origin-when-cross-origin"
    assert "no-store" in res.headers["cache-control"]


def test_production_disables_docs_and_debug(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "prod.db"))
    monkeypatch.setenv("OUTPOST_ENV", "production")
    monkeypatch.setenv("AUTH_SECRET_KEY", "test-production-secret-key-32bytes")
    app = create_app()
    assert app.debug is False
    with TestClient(app) as client:
        assert client.get("/docs").status_code == 404
        assert client.get("/openapi.json").status_code == 404


def test_clinician_routes_require_auth(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "auth.db"))
    app = create_app()
    with TestClient(app) as client:
        assert client.get("/cases").status_code == 401
        assert client.get("/cases/nonexistent").status_code == 401
        assert client.get("/eval/summary").status_code == 401
        assert (
            client.patch(
                "/cases/nonexistent/review",
                json={"decision": "confirmed"},
            ).status_code
            == 401
        )


def test_xss_payload_sanitized_in_sync_and_review(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "xss.db"))
    app = create_app()
    device_headers = {"X-Device-Token": "a" * 64}
    with TestClient(app) as client:
        login_res = client.post(
            "/auth/login",
            json={
                "email": "clinician@outpost.local",
                "password": "demo-clinician-password",
            },
        )
        assert login_res.status_code == 200
        headers = {"Authorization": f"Bearer {login_res.json()['token']}"}

        sync_res = client.post(
            "/sync",
            headers=device_headers,
            json={
                "cases": [
                    {
                        "id": "case-xss-1",
                        "created_at": "2026-12-15T12:00:00Z",
                        "for_whom": "myself",
                        "symptoms_json": '["fever"]',
                        "answers_json": '{"duration":"today"}',
                        "red_flags_json": "[]",
                        "level": "homeCare",
                        "reason": "<script>alert(1)</script>Mild fever observed.",
                        "citation": "<b>WHO</b> Primary Care",
                        "needs_review": True,
                    }
                ]
            },
        )
        assert sync_res.status_code == 200

        review_res = client.patch(
            "/cases/case-xss-1/review",
            headers=headers,
            json={
                "decision": "confirmed",
                "note": "<img src=x onerror=alert(1)>Follow up tomorrow",
            },
        )
        assert review_res.status_code == 200
        body = review_res.json()
        assert "<script>" not in body["reason"]
        assert "<img" not in (body["clinician_note"] or "")
        assert "Follow up tomorrow" in (body["clinician_note"] or "")
        assert body["reviewed_by"] == "clinician@outpost.local"


def test_password_hashing_uses_owasp_600k_random_salt() -> None:
    h1 = hash_password("StrongPass!123")
    h2 = hash_password("StrongPass!123")
    assert h1.startswith("pbkdf2_sha256$600000$")
    assert h1 != h2  # unique random salt every time
    assert verify_password("StrongPass!123", h1) is True
    assert verify_password("WrongPass", h1) is False


def test_login_rate_limiting_enforced(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "rl.db"))
    app = create_app()
    with TestClient(app) as client:
        statuses = [
            client.post(
                "/auth/login",
                json={"email": "clinician@outpost.local", "password": "bad"},
            ).status_code
            for _ in range(12)
        ]
    assert 429 in statuses


def test_sync_explain_transcribe_require_device_token(tmp_path: Path, monkeypatch) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "devauth.db"))
    app = create_app()
    with TestClient(app) as client:
        assert client.post("/sync", json={"cases": []}).status_code == 401
        assert (
            client.post(
                "/sync",
                headers={"X-Device-Token": "short"},
                json={"cases": []},
            ).status_code
            == 401
        )
        assert (
            client.post(
                "/explain",
                json={
                    "for_whom": "myself",
                    "symptoms": ["fever"],
                    "red_flags": [],
                    "triage_level": "homeCare",
                    "language": "en",
                },
            ).status_code
            == 401
        )
        assert (
            client.post(
                "/transcribe",
                files={"file": ("sample.wav", b"RIFFfake", "audio/wav")},
                data={"language": "bn"},
            ).status_code
            == 401
        )


def test_sync_blocks_cross_device_overwrite_and_idor_polling(
    tmp_path: Path, monkeypatch
) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "idor.db"))
    app = create_app()
    device_a = {"X-Device-Token": "a" * 64}
    device_b = {"X-Device-Token": "b" * 64}
    with TestClient(app) as client:
        login_res = client.post(
            "/auth/login",
            json={
                "email": "clinician@outpost.local",
                "password": "demo-clinician-password",
            },
        )
        clinician_headers = {"Authorization": f"Bearer {login_res.json()['token']}"}

        # Device A uploads case-secret-1
        res_a = client.post(
            "/sync",
            headers=device_a,
            json={
                "cases": [
                    {
                        "id": "case-secret-1",
                        "created_at": "2026-12-15T12:00:00Z",
                        "for_whom": "myself",
                        "symptoms_json": '["fever"]',
                        "answers_json": '{"duration":"today"}',
                        "red_flags_json": "[]",
                        "level": "seeClinicianToday",
                        "reason": "Original patient case",
                        "citation": "WHO Primary Care",
                        "needs_review": True,
                    }
                ]
            },
        )
        assert res_a.status_code == 200
        assert res_a.json()["synced_ids"] == ["case-secret-1"]

        # Device B tries to poison/overwrite case-secret-1 -> must be rejected
        res_b_overwrite = client.post(
            "/sync",
            headers=device_b,
            json={
                "cases": [
                    {
                        "id": "case-secret-1",
                        "created_at": "2026-12-15T12:05:00Z",
                        "for_whom": "myself",
                        "symptoms_json": '["headache"]',
                        "answers_json": '{"duration":"today"}',
                        "red_flags_json": "[]",
                        "level": "homeCare",
                        "reason": "Poisoned overwrite",
                        "citation": "Fake",
                        "needs_review": False,
                    }
                ]
            },
        )
        assert res_b_overwrite.status_code == 200
        assert res_b_overwrite.json()["synced_ids"] == []

        # Clinician reviews case-secret-1
        rev = client.patch(
            "/cases/case-secret-1/review",
            headers=clinician_headers,
            json={"decision": "confirmed", "note": "Private clinician follow-up note."},
        )
        assert rev.status_code == 200
        assert rev.json()["reason"] == "Original patient case"
        assert rev.json()["reviewed_by"] == "clinician@outpost.local"

        # Device B polls for Device A's case decision -> IDOR blocked (empty decisions)
        idor_poll = client.post(
            "/sync",
            headers=device_b,
            json={"cases": [], "synced_case_ids": ["case-secret-1"]},
        )
        assert idor_poll.status_code == 200
        assert idor_poll.json()["decisions"] == []

        # Device A polls for its own case decision -> succeeds
        owner_poll = client.post(
            "/sync",
            headers=device_a,
            json={"cases": [], "synced_case_ids": ["case-secret-1"]},
        )
        assert owner_poll.status_code == 200
        assert len(owner_poll.json()["decisions"]) == 1
        assert owner_poll.json()["decisions"][0]["case_id"] == "case-secret-1"


def test_xff_spoofing_cannot_bypass_rate_limit_by_default(
    tmp_path: Path, monkeypatch
) -> None:
    monkeypatch.setenv("OUTPOST_DB_PATH", str(tmp_path / "xff.db"))
    monkeypatch.delenv("TRUST_PROXY_HEADERS", raising=False)
    app = create_app()
    with TestClient(app) as client:
        statuses = [
            client.post(
                "/auth/login",
                headers={"X-Forwarded-For": f"203.0.113.{i}"},
                json={"email": "clinician@outpost.local", "password": "bad"},
            ).status_code
            for i in range(12)
        ]
    assert 429 in statuses
