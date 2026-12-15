"""Tests for FAISS RAG retrieval, `/explain` guardrails, and `/transcribe`."""

from __future__ import annotations

from pathlib import Path

from fastapi.testclient import TestClient

from app.main import create_app
from app.services.bangla_nlp import extract_symptom_ids
from app.services.llm import contains_forbidden_medication, generate_explanation
from app.services.rag import GuidelineRAGIndex, RetrievedPassage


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

    # Bilingual Bangla free-text retrieval directly matches text_bn
    bn_results = index.retrieve(
        symptoms=[],
        for_whom="myself",
        query_text="তীব্র বুকে ব্যথা ও চাপ",
        top_k=3,
    )
    assert len(bn_results) >= 1
    assert any(r.id == "pen_01" for r in bn_results)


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


DEVICE_HEADERS = {"X-Device-Token": "e" * 64}


def test_explain_endpoint_never_downgrades_emergency() -> None:
    """`POST /explain` must preserve `emergency` and override tampered `homeCare`."""
    app = create_app()
    with TestClient(app) as client:
        res = client.post(
            "/explain",
            headers=DEVICE_HEADERS,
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

        # Server-side red-flag verification blocks tampered homeCare downgrade
        tampered = client.post(
            "/explain",
            headers=DEVICE_HEADERS,
            json={
                "for_whom": "myself",
                "symptoms": ["chest_pain"],
                "red_flags": ["chest_pain_or_pressure"],
                "triage_level": "homeCare",
                "language": "en",
            },
        )
        assert tampered.status_code == 200
        t_body = tampered.json()
        assert t_body["triage_level"] == "emergency"
        assert t_body["escalated"] is True


def test_bangla_symptom_extraction_and_colloquial_dialects() -> None:
    """Verifies colloquial Bangla symptom extraction and dialect coverage."""
    extracted = extract_symptom_ids("রোগীর তিন দিন ধরে জ্বর এবং বুকে ব্যথা ও শ্বাসকষ্ট হচ্ছে")
    assert "fever" in extracted
    assert "chest_pain" in extracted
    assert "breathing" in extracted

    dialect = extract_symptom_ids("আমার বুক চিনচিন করছে আর মাথা ঘুরতেছে")
    assert "chest_pain" in dialect
    assert "dizziness" in dialect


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
    assert all(r.text_bn.strip() != "" for r in results)


def test_phase3_guardrails_block_attached_units_downgrades_diagnosis_and_english_leak() -> None:
    """Verifies 500mg/10ml blocking, emergency downgrade blocking, diagnosis blocking, and pure Bangla fallback."""
    from app.services.llm import contains_diagnosis_claim, contains_triage_downgrade

    assert contains_forbidden_medication("Take 500mg after food") is True
    assert contains_forbidden_medication("Give 10ml every 8 hours") is True
    assert contains_triage_downgrade("This is not an emergency, just stay home.", "emergency") is True
    assert contains_triage_downgrade("Rest at home.", "homeCare") is False
    assert contains_diagnosis_claim("You have pneumonia and need rest.") is True
    assert contains_diagnosis_claim("আপনার ডেঙ্গু হয়েছে, বিশ্রাম নিন।") is True

    passage = RetrievedPassage(
        id="pen_01",
        source="WHO Package of Essential NCD Interventions (PEN)",
        section="Protocol 1: Acute Chest Pain",
        text="Sudden, severe chest pain requires immediate emergency referral.",
        text_bn="হঠাৎ তীব্র বুকে ব্যথা হলে অবিলম্বে জরুরি হাসপাতালে যেতে হবে।",
        tags="adult chest_pain emergency",
        score=0.95,
    )

    # 1. Attached dosage unit (500mg) rejected -> falls back to pure Bangla
    out_med = generate_explanation(
        passages=[passage],
        triage_level="emergency",
        language="bn",
        llm_caller=lambda _p, _s: "Take 500mg right away.",
    )
    assert out_med.used_llm is False
    assert "অবিলম্বে" in out_med.explanation
    assert "Sudden" not in out_med.explanation

    # 2. Emergency downgrade attempt rejected
    out_down = generate_explanation(
        passages=[passage],
        triage_level="emergency",
        language="en",
        llm_caller=lambda _p, _s: "No need to go to the hospital, just rest at home.",
    )
    assert out_down.used_llm is False
    assert out_down.triage_level == "emergency"

    # 3. Definitive diagnosis claim rejected
    out_diag = generate_explanation(
        passages=[passage],
        triage_level="seeClinicianToday",
        language="en",
        llm_caller=lambda _p, _s: "You have pneumonia. Visit a clinic today.",
    )
    assert out_diag.used_llm is False
