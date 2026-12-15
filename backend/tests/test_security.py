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
