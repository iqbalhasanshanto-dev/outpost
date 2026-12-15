"""Evaluation summary router (`GET /eval/summary`) reading structured JSON artifacts."""

from __future__ import annotations

import json
import logging
from pathlib import Path
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, status

from app.auth import require_clinician

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/eval", tags=["eval"])

REPO_ROOT = Path(__file__).resolve().parents[3]
VIGNETTES_PATH = REPO_ROOT / "eval" / "vignettes.json"
SUMMARY_JSON_PATH = REPO_ROOT / "eval" / "results_summary.json"


@router.get("/summary")
def get_eval_summary(
    _clinician: dict[str, str] = Depends(require_clinician),
) -> dict[str, Any]:
    """Returns structured vignette, Bangla NLP, bilingual RAG, and guardrail metrics."""
    if not VIGNETTES_PATH.exists():
        logger.error("Evaluation vignettes file missing at %s", VIGNETTES_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Evaluation vignettes file is missing.",
        )

    try:
        raw = json.loads(VIGNETTES_PATH.read_text(encoding="utf-8"))
        vignettes = raw.get("vignettes") if isinstance(raw, dict) else raw
        if not isinstance(vignettes, list) or not vignettes:
            raise ValueError("vignettes.json must contain a non-empty 'vignettes' array")
    except Exception as exc:
        logger.exception("Failed to read or parse %s", VIGNETTES_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Evaluation vignettes file could not be parsed.",
        ) from exc

    breakdown = {"emergency": 0, "seeClinicianToday": 0, "homeCare": 0}
    for item in vignettes:
        if not isinstance(item, dict):
            continue
        expected = str(item.get("expectedLevel") or item.get("expected_level") or "")
        if expected in breakdown:
            breakdown[expected] += 1
    total_vignettes = len(vignettes)

    if not SUMMARY_JSON_PATH.exists():
        logger.error("Structured evaluation summary missing at %s", SUMMARY_JSON_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Structured evaluation summary JSON is missing.",
        )

    try:
        summary = json.loads(SUMMARY_JSON_PATH.read_text(encoding="utf-8"))
        metrics = summary.get("metrics")
        if not isinstance(metrics, list) or not metrics:
            raise ValueError("results_summary.json must include non-empty 'metrics'")
    except Exception as exc:
        logger.exception("Failed to read or parse %s", SUMMARY_JSON_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Structured evaluation summary could not be parsed.",
        ) from exc

    return {
        "total_vignettes": total_vignettes,
        "breakdown": breakdown,
        "llm_mode": summary.get("llm_mode", "Deterministic WHO Fallback"),
        "metrics": metrics,
    }
