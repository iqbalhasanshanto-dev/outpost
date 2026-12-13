"""Tests for FAISS RAG retrieval, `/explain` guardrails, and `/transcribe`."""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from app.main import create_app
from app.services.llm import contains_forbidden_medication, generate_explanation
from app.services.rag import GuidelineRAGIndex, RetrievedPassage
from app.services.whisper import extract_symptom_ids


def test_faiss_rag_retrieves_grounded_who_passages(tmp_path: Path) -> None:
    """FAISS index builds from who_guidelines.json and retrieves pediatric cough/dyspnea."""
    source_json = Path(__file__).resolve().parents[1] / "app" / "data" / "who_guidelines.json"
    (tmp_path / "who_guidelines.json").write_text(
        source_json.read_text(encoding="utf-8"),
        encoding="utf-8",
    )

    index = GuidelineRAGIndex(data_dir=tmp_path)
    results = index.retrieve(
        symptoms=["cough", "breathing"],
        for_whom="child",
        top_k=3,
    )

    assert len(results) >= 1
    assert any("IMCI" in r.source or "ETAT" in r.source for r in results)
    assert all(not contains_forbidden_medication(r.text) for r in results)


def test_empty_retrieval_returns_escalation_instead_of_hallucination() -> None:
    """Empty retrieval must escalate homeCare -> seeClinicianToday and never call LLM."""
    outcome = generate_explanation(
        passages=[],
        triage_level="homeCare",
        language="en",
        llm_caller=lambda _p, _s: "Should never be called",
    )

    assert outcome.escalated is True
    assert outcome.used_llm is False
    assert outcome.triage_level == "seeClinicianToday"
    assert outcome.citations == []
    assert "clinician today" in outcome.explanation.lower()


def test_medication_guardrail_rejects_unsafe_llm_output() -> None:
    """If an LLM mentions a medication or dosage, output is discarded for safe fallback."""
    passage = RetrievedPassage(
        id="pcg_07",
        source="WHO Primary Care Clinical Guidelines",
        section="Chapter 10: Mild Headache and Supportive Rest",
        text="Mild headache without fever or stiff neck can be managed with quiet rest and hydration.",
        tags="adult headache mild home_care",
        score=0.9,
    )

    outcome = generate_explanation(
        passages=[passage],
        triage_level="homeCare",
        language="en",
        llm_caller=lambda _p, _s: "Take 500 mg paracetamol tablet every 6 hours.",
    )

    assert outcome.used_llm is False
    assert not contains_forbidden_medication(outcome.explanation)
    assert "Chapter 10" in outcome.explanation


def test_explain_endpoint_never_downgrades_emergency() -> None:
    """`POST /explain` must preserve `emergency` even if retrieved passages are mild."""
    app = create_app()
    with TestClient(app) as client:
        res = client.post(
            "/explain",
            json={
                "for_whom": "myself",
                "symptoms": ["headache"],
                "red_flags": ["chest_pain_or_pressure"],
                "triage_level": "emergency",
                "language": "bn",
            },
        )
        assert res.status_code == 200
        body = res.json()
        assert body["triage_level"] == "emergency"
        assert len(body["citations"]) >= 1
        assert not contains_forbidden_medication(body["explanation"])


def test_transcribe_endpoint_and_bangla_symptom_extraction() -> None:
    """Verifies Bangla symptom keyword extraction and `/transcribe` validation."""
    extracted = extract_symptom_ids("রোগীর তিন দিন ধরে জ্বর এবং বুকে ব্যথা ও শ্বাসকষ্ট হচ্ছে")
    assert "fever" in extracted
    assert "chest_pain" in extracted
    assert "breathing" in extracted

    app = create_app()
    with TestClient(app) as client:
        empty_res = client.post(
            "/transcribe",
            files={"file": ("empty.wav", b"", "audio/wav")},
            data={"language": "bn"},
        )
        assert empty_res.status_code == 400

        unconfigured_res = client.post(
            "/transcribe",
            files={"file": ("sample.wav", b"RIFFfakewavbytes", "audio/wav")},
            data={"language": "bn"},
        )
        assert unconfigured_res.status_code == 503
        assert "WHISPER_API_KEY" in unconfigured_res.json()["detail"]


def test_bangla_medication_guardrail_and_diarrhea_rag(tmp_path: Path) -> None:
    """Bangla medication leaks are rejected and Flutter `diarrhea` ID retrieves WHO passages."""
    assert contains_forbidden_medication("জ্বর কমাতে নাপা ৫০০ মি.গ্রা. ট্যাবলেট খান") is True
    assert contains_forbidden_medication("পর্যাপ্ত বিশুদ্ধ পানি পান করুন ও বিশ্রাম নিন") is False

    passage = RetrievedPassage(
        id="imci_diarrhea",
        source="WHO IMCI Chart Booklet",
        section="Diarrhoea and Dehydration",
        text="Give extra fluid and seek clinician care if signs of dehydration appear.",
        tags="child diarrhea vomiting dehydration",
        score=0.9,
    )
    outcome = generate_explanation(
        passages=[passage],
        triage_level="homeCare",
        language="bn",
        llm_caller=lambda _p, _s: "মেট্রোনিডাজল ট্যাবলেট ও অ্যান্টিবায়োটিক দিন।",
    )
    assert outcome.used_llm is False
    assert not contains_forbidden_medication(outcome.explanation)

    source_json = Path(__file__).resolve().parents[1] / "app" / "data" / "who_guidelines.json"
    (tmp_path / "who_guidelines.json").write_text(
        source_json.read_text(encoding="utf-8"),
        encoding="utf-8",
    )
    index = GuidelineRAGIndex(data_dir=tmp_path)
    results = index.retrieve(symptoms=["diarrhea"], for_whom="child", top_k=3)
    assert len(results) >= 1
