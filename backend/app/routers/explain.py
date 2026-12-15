"""FastAPI `/explain` router returning retrieval-constrained WHO explanations.

Re-verifies deterministic WHO red flags server-side before generating any
explanation so a buggy or tampered client can never downgrade an Emergency
(e.g., sending `triage_level: "homeCare"` alongside `chest_pain_or_pressure`).
"""

from __future__ import annotations

from typing import Literal, Optional

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.auth import require_device_or_clinician
from app.schemas import ForWhomLiteral, TriageLevelLiteral
from app.services.llm import generate_explanation
from app.services.rag import rag_index
from app.services.triage_engine import enforce_non_downgrade, evaluate_red_flags

router = APIRouter(tags=["explain"])


class ExplainRequest(BaseModel):
    """Input payload for `POST /explain`."""

    for_whom: ForWhomLiteral
    symptoms: list[str] = Field(default_factory=list, max_length=25)
    red_flags: list[str] = Field(default_factory=list, max_length=25)
    triage_level: TriageLevelLiteral
    severity: Literal["mild", "moderate", "severe"] = "mild"
    is_young_infant: bool = False
    query_text: Optional[str] = Field(default=None, max_length=500)
    language: Literal["bn", "en"] = "bn"


class CitationOut(BaseModel):
    """WHO guideline citation attached to an explanation."""

    id: str
    source: str
    section: str


class ExplainResponse(BaseModel):
    """Grounded explanation response (never downgrades `triage_level`)."""

    triage_level: TriageLevelLiteral
    explanation: str
    citations: list[CitationOut]
    used_llm: bool
    escalated: bool


@router.post("/explain", response_model=ExplainResponse)
def explain_triage(
    payload: ExplainRequest,
    _actor: dict[str, str] = Depends(require_device_or_clinician),
) -> ExplainResponse:
    """Server-verifies red flags, retrieves bilingual WHO passages, and applies guardrails."""
    # Server-side red-flag verification: never trust client to downgrade an emergency.
    matched_red_flags = evaluate_red_flags(
        for_whom=payload.for_whom,
        symptoms=payload.symptoms,
        danger_signs=payload.red_flags,
        severity=payload.severity,
        is_young_infant=payload.is_young_infant,
    )
    server_floor = "emergency" if matched_red_flags else None
    effective_level, server_escalated = enforce_non_downgrade(
        payload.triage_level,
        server_floor,
    )

    combined_red_flags = sorted(set(payload.red_flags) | set(matched_red_flags))
    passages = rag_index.retrieve(
        symptoms=payload.symptoms,
        for_whom=payload.for_whom,
        red_flags=combined_red_flags,
        query_text=payload.query_text,
        top_k=3,
    )
    outcome = generate_explanation(
        passages=passages,
        triage_level=effective_level,
        language=payload.language,
    )
    return ExplainResponse(
        triage_level=outcome.triage_level,
        explanation=outcome.explanation,
        citations=[CitationOut(**c) for c in outcome.citations],
        used_llm=outcome.used_llm,
        escalated=outcome.escalated or server_escalated,
    )
