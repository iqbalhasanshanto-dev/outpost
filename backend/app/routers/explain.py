"""FastAPI `/explain` router returning retrieval-constrained WHO explanations."""

from __future__ import annotations

from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.auth import require_device_or_clinician
from app.schemas import ForWhomLiteral, TriageLevelLiteral
from app.services.llm import generate_explanation
from app.services.rag import rag_index

router = APIRouter(tags=["explain"])


class ExplainRequest(BaseModel):
    """Input payload for `POST /explain`."""

    for_whom: ForWhomLiteral
    symptoms: list[str] = Field(default_factory=list, max_length=25)
    red_flags: list[str] = Field(default_factory=list, max_length=25)
    triage_level: TriageLevelLiteral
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
    """Retrieves WHO passages via FAISS and rewrites them with strict guardrails."""
    passages = rag_index.retrieve(
        symptoms=payload.symptoms,
        for_whom=payload.for_whom,
        red_flags=payload.red_flags,
        top_k=3,
    )
    outcome = generate_explanation(
        passages=passages,
        triage_level=payload.triage_level,
        language=payload.language,
    )
    return ExplainResponse(
        triage_level=outcome.triage_level,
        explanation=outcome.explanation,
        citations=[CitationOut(**c) for c in outcome.citations],
        used_llm=outcome.used_llm,
        escalated=outcome.escalated,
    )
