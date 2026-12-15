"""Regression tests verifying that root fixes replaced old patches/fallbacks."""

from __future__ import annotations

import logging
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app import auth
from app.db.database import init_db, open_connection
from app.main import create_app
from app.routers import eval as eval_router
from app.services.llm import generate_explanation
from app.services.rag import RetrievedPassage
from app.services.whisper import WhisperNotConfiguredError, extract_symptom_ids, transcribe_audio


def test_whisper_extracts_canonical_flutter_symptom_ids() -> None:
    """Whisper keyword extractor must emit Flutter's canonical `diarrhea` and `breathing` IDs."""
    extracted = extract_symptom_ids("রোগীর পাতলা পায়খানা, কাশি, গলা ব্যথা এবং মাথা ঘুরতেছে")
    assert "diarrhea" in extracted
    assert "breathing" in extracted
    assert "dizziness" in extracted
    assert "vomiting_diarrhea" not in extracted
    assert "cough" not in extracted


def test_whisper_negation_and_boundary_safety() -> None:
    """Negated symptoms and unrelated substrings must never false-trigger."""
    assert extract_symptom_ids("No chest pain") == []
    assert extract_symptom_ids("আমার বুকে ব্যথা নেই") == []
    assert extract_symptom_ids("আমার রক্তচাপ বেশি") == []
    assert extract_symptom_ids("I drank cold water") == []
    assert extract_symptom_ids("acute headache") == ["headache"]
    assert extract_symptom_ids("Fever but no chest pain") == ["fever"]


def test_whisper_raises_when_api_key_unset(monkeypatch: pytest.MonkeyPatch) -> None:
    """Unconfigured Whisper must raise instead of returning a fake 200 transcript."""
    monkeypatch.delenv("WHISPER_API_KEY", raising=False)
    with pytest.raises(WhisperNotConfiguredError):
        transcribe_audio(audio_bytes=b"RIFFfake", language="bn")


def test_eval_summary_parses_real_breakdown_and_fails_honestly_when_missing(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    """`GET /eval/summary` must return real 15/15/15 counts and 503 when artifacts are missing."""
    db_file = tmp_path / "eval_test.db"
    monkeypatch.setenv("OUTPOST_DB_PATH", str(db_file))
    init_db(str(db_file))

    app = create_app()
    with TestClient(app) as client:
        login = client.post(
            "/auth/login",
            json={
                "email": "clinician@outpost.local",
                "password": "demo-clinician-password",
            },
        )
        assert login.status_code == 200
        headers = {"Authorization": f"Bearer {login.json()['token']}"}

        ok_res = client.get("/eval/summary", headers=headers)
        assert ok_res.status_code == 200
        body = ok_res.json()
        assert body["total_vignettes"] == 60
        assert body["breakdown"] == {
            "emergency": 25,
            "seeClinicianToday": 20,
            "homeCare": 15,
        }

        # Pointing to a missing file must return 503, NOT fake 100.0% metrics.
        monkeypatch.setattr(eval_router, "SUMMARY_MD_PATH", tmp_path / "missing.md")
        missing_res = client.get("/eval/summary", headers=headers)
        assert missing_res.status_code == 503

        # Corrupt JSON must also return 503.
        corrupt = tmp_path / "corrupt.json"
        corrupt.write_text("{not valid json", encoding="utf-8")
        monkeypatch.setattr(eval_router, "VIGNETTES_PATH", corrupt)
        corrupt_res = client.get("/eval/summary", headers=headers)
        assert corrupt_res.status_code == 503


def test_llm_failure_is_logged_not_silently_swallowed(caplog: pytest.LogCaptureFixture) -> None:
    """When an LLM call throws, `generate_explanation` must log the error before falling back."""
    passage = RetrievedPassage(
        id="pcg_01",
        source="WHO Primary Care",
        section="Fever",
        text="Drink fluids and seek care if danger signs develop.",
        tags="fever",
        score=0.95,
    )

    def _boom(_prompt: str, _system: str) -> str:
        raise RuntimeError("simulated upstream API failure")

    with caplog.at_level(logging.ERROR, logger="app.services.llm"):
        outcome = generate_explanation(
            passages=[passage],
            triage_level="homeCare",
            language="en",
            llm_caller=_boom,
        )

    assert outcome.used_llm is False
    assert any("LLM explanation call failed" in rec.message for rec in caplog.records)


def test_auth_secret_required_in_production(monkeypatch: pytest.MonkeyPatch) -> None:
    """Production mode must fail fast if `AUTH_SECRET_KEY` is unset."""
    monkeypatch.setenv("OUTPOST_ENV", "production")
    monkeypatch.delenv("AUTH_SECRET_KEY", raising=False)
    with pytest.raises(RuntimeError, match="AUTH_SECRET_KEY"):
        auth._get_secret_key()


def test_demo_clinician_not_seeded_in_production_by_default(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    """Production init_db must not seed the hardcoded demo clinician unless opted in."""
    monkeypatch.setenv("OUTPOST_ENV", "production")
    monkeypatch.delenv("OUTPOST_DEMO_MODE", raising=False)
    monkeypatch.delenv("DEMO_CLINICIAN_PASSWORD", raising=False)

    db_file = tmp_path / "prod_test.db"
    init_db(str(db_file))
    conn = open_connection(str(db_file))
    try:
        count = conn.execute("SELECT COUNT(*) FROM clinicians").fetchone()[0]
    finally:
        conn.close()
    assert count == 0
