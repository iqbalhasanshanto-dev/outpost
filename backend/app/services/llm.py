"""Retrieval-constrained LLM explanation service per `rules.md` Section 3.

Enforces all Outpost safety boundaries:
1. Never diagnoses; only explains urgency and next steps.
2. Never mentions medication names, brands, or dosages (English or Bangla,
   including attached units like 500mg/10ml, ORS/zinc dosing, and local brands).
3. Never downgrades `triage_level` (especially `emergency`), including soft
   downgrade phrasing ("looks mild", "you can probably wait", "monitor first").
4. May ONLY rewrite retrieved WHO guideline passages; if retrieval is empty,
   returns an escalation notice instead of hallucinating.
5. Defaults to deterministic grounded WHO summaries in pure Bangla or English
   when `LLM_API_KEY` is unset or when LLM output violates any safety guardrail.
"""

from __future__ import annotations

import logging
import os
import re
from dataclasses import dataclass
from typing import Callable, Literal, Optional

from app.services.rag import RetrievedPassage

logger = logging.getLogger(__name__)

# Medication / brand / dosage patterns strictly forbidden in patient-facing output.
# Includes attached numeric dosage units ("500mg", "10ml"), Bangladesh brands,
# and common dosing instructions ("per kg", "every 6 hours", "times a day").
FORBIDDEN_MEDICATION_PATTERN = re.compile(
    r"(?:"
    r"\b(?:"
    r"paracetamol|acetaminophen|ibuprofen|aspirin|amoxicillin|azithromycin|"
    r"antibiotic|antibiotics|penicillin|metronidazole|omeprazole|naproxen|"
    r"ciprofloxacin|cefixime|ceftriaxone|cefuroxime|cephalexin|clindamycin|"
    r"diclofenac|ketorolac|cetirizine|fexofenadine|loratadine|chlorpheniramine|"
    r"histacin|pantoprazole|esomeprazole|ranitidine|antacid|salbutamol|albuterol|"
    r"montelukast|monas|insulin|metformin|amlodipine|losartan|atenolol|"
    r"steroid|dexamethasone|prednisolone|hydrocortisone|doxycycline|clotrimazole|"
    r"zinc|ors|oral\s+rehydration\s+salts?|saline\s+packet|napa|seclo|ace|"
    r"maxpro|sergel|filmet|amodis|fimoxyl|zimax|algin|tufnil|renova|"
    r"tablet|tablets|capsule|capsules|syrup|suspension|suppository|"
    r"injection|iv\s+fluid|ointment|cream|drops|inhaler|nebulizer|"
    r"mg|ml|mcg|dose|doses|dosage|dosing|prescribe|prescription|medication|medicine"
    r")\b"
    r"|\b\d+(?:\.\d+)?\s*(?:mg|ml|mcg|g|iu|teaspoons?|tablespoons?|tsp|tbsp)\b"
    r"|\b(?:per\s+kg|mg/kg|times?\s+a\s+day|every\s+\d+\s+hours?)\b"
    r")",
    re.IGNORECASE,
)

# Bangla medication names, Bangladesh brands, and dosage phrases.
FORBIDDEN_BANGLA_MEDICATION_PATTERN = re.compile(
    r"("
    r"প্যারাসিটামল|নাপা|এইস|অ্যাসপিরিন|আইবুপ্রোফেন|"
    r"অ্যান্টিবায়োটিক|অ্যান্টিবায়োটিক|অ্যামোক্সিসিলিন|অ্যাজিথ্রোমাইসিন|"
    r"সিপ্রোফ্লক্সাসিন|সেফিক্সিম|সেফট্রায়াক্সোন|সেফট্রায়াক্সোন|সেফুরোক্সিম|"
    r"ডাইক্লোফেনাক|হিস্টাসিন|সেটিরিজিন|ফেক্সোফেনাডিন|"
    r"প্যান্টোপ্রাজল|ইসোমিপ্রাজল|ম্যাক্সপ্রো|সার্জেল|সালবুটামল|মনাস|"
    r"ইনসুলিন|মেটফরমিন|অ্যামলোডিপিন|লোসারটান|"
    r"স্টেরয়েড|স্টেরয়েড|মেট্রোনিডাজল|ফিলমেট|ওমিপ্রাজল|সেকলো|পেনিসিলিন|"
    r"জিঙ্ক|জিংক|ওআরএস\s*ডোজ|ওরস্যালাইন\s*(?:প্যাকেট|ডোজ|চামচ)|"
    r"ট্যাবলেট|ক্যাপসুল|সিরাপ|সাপোজিটরি|ইনজেকশন|মলম|ইনহেলার|"
    r"মি\.গ্রা\.|মিগ্রা|মি\.লি\.|মিলি|ডোজ|মাত্রা|চামচ|"
    r"দিনে\s*[১-৯0-9]+\s*বার|ঘণ্টা\s*পর\s*পর|ঘন্টা\s*পর\s*পর|"
    r"ওষুধ\s*খান|ঔষধ\s*খান|ওষুধ\s*দিন|ঔষধ\s*দিন|খাওয়ান|খাওয়ান"
    r")"
)

# Patterns that attempt to downgrade an assigned Emergency triage level
# (both explicit and soft downgrade phrasing).
EMERGENCY_DOWNGRADE_PATTERN = re.compile(
    r"(?:"
    r"\b(?:"
    r"stay\s+home|rest\s+at\s+home|manage\s+at\s+home|treat\s+at\s+home|"
    r"not\s+an\s+emergency|no\s+emergency|no\s+need\s+to\s+go\s+to\s+(?:the\s+)?hospital|"
    r"wait\s+until\s+tomorrow|wait\s+a\s+few\s+days|self[- ]?care\s+is\s+enough|"
    r"home\s+care\s+is\s+sufficient|looks\s+mild|seems\s+mild|probably\s+mild|"
    r"appears\s+mild|likely\s+mild|likely\s+harmless|probably\s+harmless|"
    r"you\s+can\s+(?:probably\s+|safely\s+)?wait|can\s+(?:probably\s+)?wait\s+and\s+(?:see|monitor)|"
    r"watch\s+and\s+wait|monitor\s+at\s+home|monitor\s+first|nothing\s+to\s+worry|"
    r"no\s+rush|not\s+urgent|doesn't\s+seem\s+urgent|does\s+not\s+seem\s+urgent"
    r")\b"
    r"|(?:বাড়িতে\s+বিশ্রাম|বাড়িতে\s+বিশ্রাম|জরুরি\s+নয়|জরুরি\s+নয়|"
    r"হাসপাতালে\s+যাওয়ার\s+দরকার\s+নেই|হাসপাতালে\s+যাওয়ার\s+দরকার\s+নেই|"
    r"আগামীকাল\s+পর্যন্ত\s+অপেক্ষা|অপেক্ষা\s+করতে\s+পারেন|অপেক্ষা\s+করে\s+দেখুন|"
    r"চিন্তার\s+কিছু\s+নেই|মনে\s+হচ্ছে\s+হালকা|হালকা\s+মনে\s+হচ্ছে|"
    r"বাড়িতে\s+থেকে\s+পর্যবেক্ষণ|বাড়িতে\s+থেকে\s+পর্যবেক্ষণ)"
    r")",
    re.IGNORECASE,
)

# Patterns claiming a definitive or probabilistic medical diagnosis (strictly forbidden).
DIAGNOSIS_CLAIM_PATTERN = re.compile(
    r"(?:"
    r"\b(?:"
    r"you\s+(?:definitely\s+|probably\s+|likely\s+)?have\s+(?:a\s+)?(?:pneumonia|dengue|malaria|meningitis|typhoid|cholera|asthma|covid|heart\s+attack|stroke|appendicitis|sepsis|eclampsia|pre-?eclampsia|gastritis|migraine|bronchitis)|"
    r"you\s+are\s+suffering\s+from|"
    r"diagnosed\s+with|"
    r"diagnosis\s+is|"
    r"(?:this|it)\s+(?:is|looks\s+like|appears\s+to\s+be)\s+(?:clearly\s+|definitely\s+|probably\s+|likely\s+)?(?:a\s+)?(?:pneumonia|dengue|malaria|meningitis|typhoid|heart\s+attack|stroke|appendicitis|sepsis)"
    r")\b"
    r"|(?:(?:সম্ভবত\s+)?আপনার\s+(?:নিউমোনিয়া|নিউমোনিয়া|ডেঙ্গু|ম্যালেরিয়া|ম্যালেরিয়া|মেনিনজাইটিস|টাইফয়েড|টাইফয়েড|হার্ট\s+অ্যাটাক|স্ট্রোক|অ্যাপেন্ডিসাইটিস)\s+(?:হয়েছে|হয়েছে|হতে\s+পারে)|"
    r"নিশ্চিতভাবে\s+রোগ\s+নির্ণয়|নিশ্চিতভাবে\s+রোগ\s+নির্ণয়|এটি\s+(?:ডেঙ্গু|নিউমোনিয়া|নিউমোনিয়া|ম্যালেরিয়া|টাইফয়েড))"
    r")",
    re.IGNORECASE,
)


@dataclass(frozen=True)
class ExplainOutcome:
    """Grounded explanation result returned by [generate_explanation]."""

    triage_level: Literal["emergency", "seeClinicianToday", "homeCare"]
    explanation: str
    citations: list[dict[str, str]]
    used_llm: bool
    escalated: bool


def contains_forbidden_medication(text: str) -> bool:
    """Returns `True` if [text] mentions any English or Bangla medication/dosage."""
    return bool(
        FORBIDDEN_MEDICATION_PATTERN.search(text)
        or FORBIDDEN_BANGLA_MEDICATION_PATTERN.search(text)
    )


def contains_triage_downgrade(
    text: str,
    triage_level: Literal["emergency", "seeClinicianToday", "homeCare"],
) -> bool:
    """Returns `True` if an Emergency explanation attempts to downgrade urgency."""
    if triage_level != "emergency":
        return False
    return bool(EMERGENCY_DOWNGRADE_PATTERN.search(text))


def contains_diagnosis_claim(text: str) -> bool:
    """Returns `True` if [text] asserts a medical diagnosis."""
    return bool(DIAGNOSIS_CLAIM_PATTERN.search(text))


def _build_system_prompt(language: Literal["bn", "en"]) -> str:
    lang_label = "simple, low-literacy Bangla" if language == "bn" else "simple, clear English"
    return (
        f"You are Outpost, a clinical triage assistant. Rewrite ONLY the provided WHO "
        f"guideline passages into {lang_label} in 2-3 short sentences.\n"
        "STRICT RULES:\n"
        "1. NEVER diagnose any disease or condition.\n"
        "2. NEVER mention any medication names, brands, tablets, syrups, ORS/zinc doses, or quantities.\n"
        "3. NEVER downgrade or soften the assigned triage urgency level.\n"
        "4. Use ONLY facts present in the retrieved WHO passages below.\n"
    )


def _deterministic_fallback(
    *,
    passages: list[RetrievedPassage],
    triage_level: Literal["emergency", "seeClinicianToday", "homeCare"],
    language: Literal["bn", "en"],
) -> str:
    """Builds a safe, grounded summary directly from the top retrieved passage."""
    top = passages[0]
    if language == "bn":
        prefix = (
            "জরুরি নির্দেশনা: অবিলম্বে নিকটস্থ হাসপাতালে যান।"
            if triage_level == "emergency"
            else "আজই চিকিৎসকের পরামর্শ নিন।"
            if triage_level == "seeClinicianToday"
            else "বাড়িতে বিশ্রাম ও নিরাপদ তরল গ্রহণ করুন।"
        )
        body_bn = top.text_bn.strip() if top.text_bn and top.text_bn.strip() else (
            "প্রাসঙ্গিক ডব্লিউএইচও নির্দেশিকা অনুযায়ী দ্রুত উপযুক্ত স্বাস্থ্যকেন্দ্রে পরামর্শ নিন।"
        )
        return f"{prefix} {body_bn}"

    prefix = (
        "Urgent action: go to a hospital immediately."
        if triage_level == "emergency"
        else "See a clinician today."
        if triage_level == "seeClinicianToday"
        else "Supportive home care and monitoring."
    )
    return f"{prefix} Based on {top.source} ({top.section}): {top.text}"


def _empty_retrieval_escalation(
    *,
    triage_level: Literal["emergency", "seeClinicianToday", "homeCare"],
    language: Literal["bn", "en"],
) -> ExplainOutcome:
    """Returns an escalation notice when no WHO passage matches (never hallucinates)."""
    effective_level: Literal["emergency", "seeClinicianToday", "homeCare"] = (
        "emergency" if triage_level == "emergency" else "seeClinicianToday"
    )
    message = (
        "প্রাসঙ্গিক কোনো ডব্লিউএইচও নির্দেশিকা পাওয়া যায়নি। নিরাপত্তার স্বার্থে আজই নিকটস্থ স্বাস্থ্যকেন্দ্রে চিকিৎসকের পরামর্শ নিন।"
        if language == "bn"
        else "No matching WHO guideline passage was retrieved. As a safety precaution, please see a clinician today."
    )
    return ExplainOutcome(
        triage_level=effective_level,
        explanation=message,
        citations=[],
        used_llm=False,
        escalated=True,
    )


def _call_configured_llm(prompt: str, system_prompt: str) -> Optional[str]:
    """Calls Gemini or OpenAI if `LLM_API_KEY` is configured; otherwise returns None."""
    api_key = os.getenv("LLM_API_KEY", "").strip()
    if not api_key:
        return None

    provider = os.getenv("LLM_PROVIDER", "gemini").strip().lower()
    model = os.getenv("LLM_MODEL", "gemini-2.5-flash").strip()

    if provider == "openai":
        from openai import OpenAI

        client = OpenAI(api_key=api_key)
        resp = client.chat.completions.create(
            model=model or "gpt-4o-mini",
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": prompt},
            ],
            temperature=0.1,
            max_tokens=220,
        )
        return (resp.choices[0].message.content or "").strip()

    from google import genai

    client = genai.Client(api_key=api_key)
    resp = client.models.generate_content(
        model=model or "gemini-2.5-flash",
        contents=f"{system_prompt}\n\n{prompt}",
    )
    return (resp.text or "").strip()


def generate_explanation(
    *,
    passages: list[RetrievedPassage],
    triage_level: Literal["emergency", "seeClinicianToday", "homeCare"],
    language: Literal["bn", "en"] = "bn",
    llm_caller: Optional[Callable[[str, str], Optional[str]]] = None,
) -> ExplainOutcome:
    """Generates a retrieval-constrained explanation for retrieved WHO passages.

    `llm_caller` is injectable for deterministic & adversarial guardrail testing.
    """
    if not passages:
        return _empty_retrieval_escalation(
            triage_level=triage_level,
            language=language,
        )

    citations = [
        {"id": p.id, "source": p.source, "section": p.section} for p in passages
    ]
    context_block = "\n\n".join(
        f"[{p.source} — {p.section}]\n{p.text}" for p in passages
    )
    user_prompt = (
        f"Assigned triage level (DO NOT CHANGE OR DOWNGRADE): {triage_level}\n\n"
        f"Retrieved WHO Passages:\n{context_block}"
    )
    system_prompt = _build_system_prompt(language)

    caller = llm_caller or _call_configured_llm
    try:
        raw_output = caller(user_prompt, system_prompt)
    except Exception:
        logger.exception(
            "LLM explanation call failed for triage_level=%s language=%s; "
            "falling back to deterministic WHO summary.",
            triage_level,
            language,
        )
        raw_output = None

    # Enforce all safety guardrails: no medication/dosage, no emergency downgrade, no diagnosis claim.
    if raw_output:
        if contains_forbidden_medication(raw_output):
            logger.warning(
                "Discarded LLM explanation violating medication guardrail "
                "for triage_level=%s language=%s.",
                triage_level,
                language,
            )
        elif contains_triage_downgrade(raw_output, triage_level):
            logger.warning(
                "Discarded LLM explanation attempting to downgrade %s "
                "for language=%s.",
                triage_level,
                language,
            )
        elif contains_diagnosis_claim(raw_output):
            logger.warning(
                "Discarded LLM explanation asserting a diagnosis "
                "for triage_level=%s language=%s.",
                triage_level,
                language,
            )
        else:
            return ExplainOutcome(
                triage_level=triage_level,
                explanation=raw_output,
                citations=citations,
                used_llm=True,
                escalated=False,
            )

    fallback = _deterministic_fallback(
        passages=passages,
        triage_level=triage_level,
        language=language,
    )
    return ExplainOutcome(
        triage_level=triage_level,
        explanation=fallback,
        citations=citations,
        used_llm=False,
        escalated=False,
    )
