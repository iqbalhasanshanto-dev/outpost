"""Canonical 14-rule deterministic WHO red-flag and 4-layer triage engine.

Shared single source of truth on the backend for:
1. Server-side red-flag verification in `POST /explain` (prevents tampered or
   buggy clients from downgrading an Emergency to Home Care).
2. The 60-vignette clinical safety evaluation suite (`eval/run_eval.py`).

Matches the 14 deterministic rules in `app/lib/domain/triage/red_flag_engine.dart`
and `dashboard/lib/triage-engine.ts`.
"""

from __future__ import annotations

from typing import Literal, Optional, Sequence

TriageLevel = Literal["emergency", "seeClinicianToday", "homeCare"]

LEVEL_RANK: dict[str, int] = {
    "homeCare": 0,
    "seeClinicianToday": 1,
    "emergency": 2,
}

# 14 canonical WHO-aligned red-flag rule IDs (matching Dart & TypeScript engines)
UNIVERSAL_RED_FLAGS: frozenset[str] = frozenset(
    {
        "chest_pain_or_pressure",
        "severe_difficulty_breathing",
        "uncontrolled_bleeding",
        "convulsions_or_unconscious",
        "fever_with_stiff_neck_or_confusion",
        "anaphylaxis_allergic_emergency",
        "stroke_fast_signs",
        "acute_poisoning_or_envenomation",
        "dengue_hemorrhagic_warning",
    }
)

CHILD_RED_FLAGS: frozenset[str] = frozenset(
    {
        "unable_to_drink_or_breastfeed",
        "vomiting_everything",
        "young_infant_danger",
    }
)

PREGNANT_RED_FLAGS: frozenset[str] = frozenset(
    {
        "pregnancy_severe_abdominal_pain_or_bleeding",
        "pregnancy_headache_blurred_vision",
    }
)

ALL_RED_FLAG_RULE_IDS: frozenset[str] = (
    UNIVERSAL_RED_FLAGS | CHILD_RED_FLAGS | PREGNANT_RED_FLAGS
)

YOUNG_INFANT_DANGER_SYMPTOMS: frozenset[str] = frozenset(
    {"fever", "breathing", "diarrhea", "bleeding", "stomach"}
)


def evaluate_red_flags(
    *,
    for_whom: str,
    symptoms: Sequence[str],
    danger_signs: Sequence[str] = (),
    severity: str = "mild",
    is_young_infant: bool = False,
) -> list[str]:
    """Returns matched canonical WHO red-flag rule IDs (empty if none)."""
    symptom_set = {s.strip() for s in symptoms if s and s.strip()}
    danger_set = {d.strip() for d in danger_signs if d and d.strip()}
    all_flags = set(symptom_set) | set(danger_set)
    is_pregnant_context = for_whom == "pregnant" or "pregnancy" in symptom_set

    # Map explicit checklist aliases to canonical rule IDs
    if "facial_swelling_or_severe_allergy" in danger_set:
        all_flags.add("anaphylaxis_allergic_emergency")
    if "sudden_face_arm_speech_weakness" in danger_set:
        all_flags.add("stroke_fast_signs")
    if "poisoning_snakebite_or_severe_burn" in danger_set:
        all_flags.add("acute_poisoning_or_envenomation")

    # Inferred deterministic red flags
    if "chest_pain" in symptom_set:
        all_flags.add("chest_pain_or_pressure")
    if "breathing" in symptom_set and severity == "severe":
        all_flags.add("severe_difficulty_breathing")
    if "bleeding" in symptom_set and severity == "severe":
        all_flags.add("uncontrolled_bleeding")
    if "rash" in symptom_set and "breathing" in symptom_set:
        all_flags.add("anaphylaxis_allergic_emergency")
    if "fever" in symptom_set and "bleeding" in symptom_set:
        all_flags.add("dengue_hemorrhagic_warning")
    if is_pregnant_context:
        if "bleeding" in symptom_set or (
            "stomach" in symptom_set and severity == "severe"
        ):
            all_flags.add("pregnancy_severe_abdominal_pain_or_bleeding")
        if "headache" in symptom_set and severity == "severe":
            all_flags.add("pregnancy_headache_blurred_vision")

    if for_whom == "child" and is_young_infant:
        has_explicit_danger = any(f != "unsure_danger_signs" for f in danger_set)
        if (symptom_set & YOUNG_INFANT_DANGER_SYMPTOMS) or has_explicit_danger:
            all_flags.add("young_infant_danger")

    applicable_flags = set(UNIVERSAL_RED_FLAGS)
    if for_whom == "child":
        applicable_flags |= CHILD_RED_FLAGS
    if is_pregnant_context:
        applicable_flags |= PREGNANT_RED_FLAGS

    return sorted(all_flags & applicable_flags)


def evaluate_triage(
    *,
    for_whom: str,
    symptoms: Sequence[str],
    danger_signs: Sequence[str] = (),
    duration: str = "today",
    severity: str = "mild",
    is_young_infant: bool = False,
) -> TriageLevel:
    """Runs the canonical 4-layer deterministic triage pipeline."""
    # Layer 1: Deterministic red flags (14 rules)
    if evaluate_red_flags(
        for_whom=for_whom,
        symptoms=symptoms,
        danger_signs=danger_signs,
        severity=severity,
        is_young_infant=is_young_infant,
    ):
        return "emergency"

    symptom_set = {s.strip() for s in symptoms if s and s.strip()}
    danger_set = {d.strip() for d in danger_signs if d and d.strip()}

    # Layer 2: Empty symptom fail-safe
    if not symptom_set:
        return "seeClinicianToday"

    # Layer 3: Base urgency level
    is_severe = severity == "severe"
    is_moderate = severity == "moderate"
    is_prolonged = duration == "3+ days"
    is_child_young_infant = for_whom == "child" and is_young_infant

    base: TriageLevel = (
        "seeClinicianToday"
        if (is_severe or is_moderate or is_prolonged or is_child_young_infant)
        else "homeCare"
    )

    # Layer 4: Uncertainty escalation
    uncertain = "unsure_danger_signs" in danger_set or (
        len(symptom_set) == 1 and "other" in symptom_set
    )
    if uncertain:
        return "emergency" if base == "seeClinicianToday" else "seeClinicianToday"

    return base


def enforce_non_downgrade(
    client_level: TriageLevel,
    server_level: Optional[TriageLevel],
) -> tuple[TriageLevel, bool]:
    """Returns `(effective_level, was_escalated)` ensuring server never downgrades."""
    if server_level is None:
        return client_level, False
    if LEVEL_RANK[server_level] > LEVEL_RANK[client_level]:
        return server_level, True
    return client_level, False
