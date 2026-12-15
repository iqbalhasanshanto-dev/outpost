"""Bilingual (Bangla + English) clinical symptom NLP extractor.

Maps colloquial spoken Bangla and English transcripts—including rural dialects,
common STT spelling variants, and clause-level negations—to canonical Outpost
symptom card IDs. Kept in parity with `app/lib/domain/triage/voice_symptom_mapper.dart`.
"""

from __future__ import annotations

import re

# Canonical bilingual keyword rules aligned with Flutter's `VoiceSymptomMapper`
# and Dashboard's `extractSymptomsFromVoice`.
SYMPTOM_KEYWORD_MAP: dict[str, tuple[str, ...]] = {
    "fever": (
        "জ্বর",
        "গা গরম",
        "শরীর গরম",
        "তাপমাত্রা",
        "কাঁপুনি",
        "কাপুনি",
        "fever",
        "temperature",
        "chills",
    ),
    "breathing": (
        "কাশি",
        "কফ",
        "শ্বাসকষ্ট",
        "শ্বাস নিতে কষ্ট",
        "দম বন্ধ",
        "দম আটকে",
        "হাঁপানি",
        "হাপানি",
        "বুক ধড়ফড়",
        "বুক ধড়ফড়",
        "গলা ব্যথা",
        "গলাব্যথা",
        "সর্দি",
        "ঠান্ডা",
        "ঠাণ্ডা",
        "cough",
        "coughing",
        "breathing",
        "shortness of breath",
        "dyspnea",
        "sore throat",
        "throat",
        "common cold",
        "cold and cough",
        "catching a cold",
    ),
    "chest_pain": (
        "বুকে ব্যথা",
        "বুকে চাপ",
        "বুক ব্যথা",
        "বুক চিনচিন",
        "বুকে চিনচিন",
        "বুক চেপে",
        "chest pain",
        "chest tightness",
        "chest pressure",
    ),
    "bleeding": (
        "রক্তক্ষরণ",
        "রক্তপাত",
        "রক্ত পড়",
        "রক্ত পড়",
        "রক্ত বের",
        "রক্ত বমি",
        "রক্ত যাচ্ছে",
        "bleeding",
        "blood",
        "hemorrhage",
    ),
    "stomach": (
        "পেটে ব্যথা",
        "পেট ব্যথা",
        "পেট খারাপ",
        "পেটে যন্ত্রণা",
        "পেট কামড়",
        "পেট কামড়",
        "পেট ফাঁপা",
        "পেট ফাপা",
        "stomach",
        "abdominal pain",
        "belly pain",
    ),
    "headache": (
        "মাথা ব্যথা",
        "মাথাব্যথা",
        "মাথা ধরে",
        "মাথা ভার",
        "headache",
        "migraine",
    ),
    "diarrhea": (
        "বমি",
        "পাতলা পায়খানা",
        "পাতলা পায়খানা",
        "বারবার পায়খানা",
        "বারবার পায়খানা",
        "ডায়রিয়া",
        "ডায়রিয়া",
        "পায়খানা হচ্ছে",
        "পায়খানা হচ্ছে",
        "vomit",
        "vomiting",
        "diarrhea",
        "diarrhoea",
    ),
    "pregnancy": (
        "গর্ভ",
        "গর্ভবতী",
        "গর্ভকালীন",
        "প্রেগন্যান্ট",
        "সন্তানসম্ভবা",
        "পোয়াতি",
        "পোয়াতি",
        "pregnant",
        "pregnancy",
    ),
    "injury": (
        "আঘাত",
        "ইনজুরি",
        "কেটে গেছে",
        "হাত কেটে",
        "পা কেটে",
        "কাটা",
        "চোট",
        "পড়ে গেছে",
        "পড়ে গেছে",
        "পড়ে গেছি",
        "পড়ে গেছি",
        "পুড়ে গেছে",
        "পুড়ে গেছে",
        "সাপে কেটে",
        "সাপে কামড়",
        "সাপে কামড়",
        "injury",
        "injured",
        "wound",
        "trauma",
        "cut",
    ),
    "rash": (
        "ফুসকুড়ি",
        "ফুসকুড়ি",
        "চুলকানি",
        "গা চুলকা",
        "র‍্যাশ",
        "র্যাশ",
        "লাল দাগ",
        "rash",
        "skin rash",
        "hives",
        "itching",
        "itchy",
    ),
    "dizziness": (
        "মাথা ঘোরা",
        "মাথা ঘুরছে",
        "মাথা ঘুরতেছে",
        "মাথা ঘোরায়",
        "মাথা ঘোরায়",
        "মাথা চক্কর",
        "চোখে অন্ধকার",
        "অজ্ঞান",
        "জ্ঞান হার",
        "dizzy",
        "dizziness",
        "faint",
        "fainting",
        "vertigo",
        "lightheaded",
    ),
    "other": (
        "দুর্বলতা",
        "খুব দুর্বল",
        "গায়ে ব্যথা",
        "গায়ে ব্যথা",
        "শরীর ব্যথা",
        "অন্যান্য",
        "weakness",
        "body ache",
        "other",
    ),
}

_CLAUSE_SPLIT_RE = re.compile(
    r"[.,;!?।]+|\s+(?:but|however|although|এবং|আর|ও|কিন্তু|তবে|শুধু|খালি)\s+",
    re.IGNORECASE,
)
_ASCII_WORD_RE = re.compile(r"^[a-z0-9\s\-]+$")
_EN_NEGATION_BEFORE_RE = re.compile(
    r"\b(no|not|without|never|denies|none|don't have|doesn't have|isn't|aren't)\b",
    re.IGNORECASE,
)
_BN_NEGATION_AFTER_RE = re.compile(
    r"(নেই|নাই|না|হয়নি|হয়নি|হচ্ছে\s*না|করছে\s*না|নয়|নয়|ছাড়া|ছাড়া)"
)


def _matches_clause(clause: str, keyword: str) -> bool:
    """Returns True if [keyword] appears in [clause] without English/Bangla negation."""
    if _ASCII_WORD_RE.match(keyword):
        pattern = re.compile(rf"\b{re.escape(keyword)}\b", re.IGNORECASE)
        for match in pattern.finditer(clause):
            before = clause[: match.start()]
            after = clause[match.end() :]
            if _EN_NEGATION_BEFORE_RE.search(before):
                continue
            if _BN_NEGATION_AFTER_RE.search(after):
                continue
            return True
        return False

    start = 0
    while True:
        idx = clause.find(keyword, start)
        if idx == -1:
            return False
        before = clause[:idx]
        after = clause[idx + len(keyword) :]
        if not _EN_NEGATION_BEFORE_RE.search(before) and not _BN_NEGATION_AFTER_RE.search(after):
            return True
        start = idx + len(keyword)


def extract_symptom_ids(transcript: str) -> list[str]:
    """Extracts unique canonical Outpost symptom IDs with negation and boundary safety."""
    normalized = transcript.strip().lower()
    if not normalized:
        return []

    clauses = [c.strip() for c in _CLAUSE_SPLIT_RE.split(normalized) if c.strip()]
    matched: list[str] = []
    seen: set[str] = set()

    for clause in clauses:
        for symptom_id, keywords in SYMPTOM_KEYWORD_MAP.items():
            if symptom_id in seen:
                continue
            if any(_matches_clause(clause, kw) for kw in keywords):
                seen.add(symptom_id)
                matched.append(symptom_id)
    return matched
