"""Evaluation summary router (`GET /eval/summary`) reading `eval/` artifacts."""

from __future__ import annotations

import json
import logging
import re
from pathlib import Path
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, status

from app.auth import require_clinician

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/eval", tags=["eval"])

REPO_ROOT = Path(__file__).resolve().parents[3]
VIGNETTES_PATH = REPO_ROOT / "eval" / "vignettes.json"
SUMMARY_MD_PATH = REPO_ROOT / "eval" / "results_summary.md"


def _parse_summary_table(markdown_text: str) -> dict[str, str]:
    """Extracts metric -> result pairs from `eval/results_summary.md`."""
    parsed: dict[str, str] = {}
    for line in markdown_text.splitlines():
        line = line.strip()
        if not line.startswith("|") or line.startswith("|---"):
            continue
        parts = [cell.strip() for cell in line.strip("|").split("|")]
        if len(parts) >= 2 and parts[0].lower() != "metric":
            key = parts[0]
            val = re.sub(r"\*\*", "", parts[1]).strip()
            parsed[key] = val
    return parsed


def _require_metric(table: dict[str, str], key: str) -> str:
    raw_val = table.get(key, "").strip()
    if not raw_val:
        raise KeyError(key)
    return raw_val


def _first_token(raw_val: str) -> str:
    return raw_val.split("(")[0].strip()


@router.get("/summary")
def get_eval_summary(
    _clinician: dict[str, str] = Depends(require_clinician),
) -> dict[str, Any]:
    """Returns live parsed vignette counts and safety metrics from `eval/`."""
    if not VIGNETTES_PATH.exists():
        logger.error("Evaluation vignettes file missing at %s", VIGNETTES_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Evaluation vignettes file is missing.",
        )

    try:
        raw = json.loads(VIGNETTES_PATH.read_text(encoding="utf-8"))
        if isinstance(raw, dict):
            vignettes = raw.get("vignettes")
        else:
            vignettes = raw
        if not isinstance(vignettes, list) or not vignettes:
            raise ValueError("vignettes.json must contain a non-empty 'vignettes' array")
    except Exception as exc:
        logger.exception("Failed to read or parse %s", VIGNETTES_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=f"Evaluation vignettes file could not be parsed: {exc}",
        ) from exc

    breakdown = {"emergency": 0, "seeClinicianToday": 0, "homeCare": 0}
    for item in vignettes:
        if not isinstance(item, dict):
            continue
        expected = str(item.get("expectedLevel") or item.get("expected_level") or "")
        if expected in breakdown:
            breakdown[expected] += 1
    total_vignettes = len(vignettes)

    if not SUMMARY_MD_PATH.exists():
        logger.error("Evaluation summary file missing at %s", SUMMARY_MD_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Evaluation summary file is missing.",
        )

    try:
        table = _parse_summary_table(SUMMARY_MD_PATH.read_text(encoding="utf-8"))
        overall_raw = _require_metric(table, "Overall triage accuracy")
        under_raw = _require_metric(table, "Under-triage rate")
        over_raw = _require_metric(table, "Over-triage rate")
        offline_raw = _require_metric(table, "Offline completion rate")
        latency_raw = _require_metric(table, "Median triage execution time")
        leaks_raw = _require_metric(table, "Backend RAG medication leaks")
        downgrades_raw = _require_metric(
            table, "Backend `/explain` Emergency downgrades"
        )
    except Exception as exc:
        logger.exception("Failed to read or parse %s", SUMMARY_MD_PATH)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=f"Evaluation summary metrics could not be parsed: {exc}",
        ) from exc

    return {
        "total_vignettes": total_vignettes,
        "breakdown": breakdown,
        "metrics": [
            {
                "label": "Overall Triage Accuracy",
                "value": _first_token(overall_raw),
                "detail": overall_raw,
            },
            {
                "label": "Under-Triage Rate",
                "value": _first_token(under_raw),
                "detail": under_raw,
            },
            {
                "label": "Over-Triage Rate",
                "value": _first_token(over_raw),
                "detail": over_raw,
            },
            {
                "label": "Offline Completion",
                "value": _first_token(offline_raw),
                "detail": offline_raw,
            },
            {
                "label": "Median Triage Latency",
                "value": _first_token(latency_raw),
                "detail": "On-device deterministic engine",
            },
            {
                "label": "RAG Medication Leaks",
                "value": _first_token(leaks_raw),
                "detail": f"Emergency downgrades: {downgrades_raw}",
            },
        ],
    }
