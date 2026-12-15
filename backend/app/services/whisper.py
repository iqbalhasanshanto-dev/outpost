"""Online Whisper transcription service and bilingual symptom keyword extractor.

When `WHISPER_API_KEY` is configured, transcribes short audio clips via OpenAI
Whisper (`whisper-1`) and maps the Bangla/English transcript to canonical
Outpost symptom card IDs with clause-level negation and word-boundary safety.
Raises `WhisperNotConfiguredError` when no API key is configured so callers
receive an explicit `503 Service Unavailable`.
"""

from __future__ import annotations

import io
import os
import re
from dataclasses import dataclass
from typing import Optional

# Canonical bilingual keyword rules aligned with Flutter's `VoiceSymptomMapper`
# and Dashboard's `extractSymptomsFromVoice`.
SYMPTOM_KEYWORD_MAP: dict[str, tuple[str, ...]] = {
    "fever": ("জ্বর", "গা গরম", "তাপমাত্রা", "fever", "temperature", "chills"),
    "breathing": (
        "কাশি",
        "শ্বাসকষ্ট",
        "শ্বাস নিতে কষ্ট",
        "দম বন্ধ",
        "গলা ব্যথা",
        "গলাব্যথা",
        "সর্দি",
        "ঠান্ডা",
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
        "bleeding",
        "blood",
        "hemorrhage",
    ),
    "stomach": (
        "পেটে ব্যথা",
        "পেট ব্যথা",
        "পেট খারাপ",
        "পেটে যন্ত্রণা",
        "stomach",
        "abdominal pain",
        "belly pain",
    ),
    "headache": ("মাথা ব্যথা", "মাথাব্যথা", "headache", "migraine"),
    "diarrhea": (
        "বমি",
        "পাতলা পায়খানা",
        "পাতলা পায়খানা",
        "ডায়রিয়া",
        "ডায়রিয়া",
        "vomit",
        "vomiting",
        "diarrhea",
        "diarrhoea",
    ),
    "pregnancy": ("গর্ভ", "গর্ভবতী", "গর্ভকালীন", "pregnant", "pregnancy"),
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
        "injury",
        "injured",
        "wound",
        "trauma",
        "cut",
    ),
    "rash": ("ফুসকুড়ি", "ফুসকুড়ি", "চুলকানি", "র‍্যাশ", "র্যাশ", "rash", "skin rash", "hives"),
    "dizziness": (
        "মাথা ঘোরা",
        "মাথা ঘুরছে",
        "মাথা ঘুরতেছে",
        "মাথা চক্কর",
        "অজ্ঞান",
        "dizzy",
        "dizziness",
        "faint",
        "fainting",
    ),
}

_CLAUSE_SPLIT_RE = re.compile(
    r"[.,;!?।]+|\s+(?:but|এবং|কিন্তু|তবে)\s+",
    re.IGNORECASE,
)
_ASCII_WORD_RE = re.compile(r"^[a-z0-9\s\-]+$")
_EN_NEGATION_BEFORE_RE = re.compile(
    r"\b(no|not|without|never|denies|none|don't have|doesn't have)\b",
    re.IGNORECASE,
)
_BN_NEGATION_AFTER_RE = re.compile(r"(নেই|নাই|না|হয়নি|হয়নি|নয়|নয়)")


class WhisperNotConfiguredError(RuntimeError):
    """Raised when online Whisper transcription is requested without an API key."""


@dataclass(frozen=True)
class TranscribeOutcome:
    """Result of transcribing an audio clip and extracting symptom IDs."""

    transcript: str
    symptom_ids: list[str]
    language: str
    used_whisper: bool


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


def transcribe_audio(
    *,
    audio_bytes: bytes,
    filename: str = "audio.wav",
    language: str = "bn",
    override_transcript: Optional[str] = None,
) -> TranscribeOutcome:
    """Transcribes audio bytes via Whisper when `WHISPER_API_KEY` is configured.

    Raises [WhisperNotConfiguredError] if `WHISPER_API_KEY` is not set.
    """
    if override_transcript is not None:
        return TranscribeOutcome(
            transcript=override_transcript,
            symptom_ids=extract_symptom_ids(override_transcript),
            language=language,
            used_whisper=True,
        )

    api_key = os.getenv("WHISPER_API_KEY", "").strip()
    if not api_key:
        raise WhisperNotConfiguredError(
            "WHISPER_API_KEY is not configured on this server."
        )

    from openai import OpenAI

    client = OpenAI(api_key=api_key)
    buffer = io.BytesIO(audio_bytes)
    buffer.name = filename or "audio.wav"

    result = client.audio.transcriptions.create(
        model="whisper-1",
        file=buffer,
        language=language,
    )
    transcript = (getattr(result, "text", "") or "").strip()
    return TranscribeOutcome(
        transcript=transcript,
        symptom_ids=extract_symptom_ids(transcript),
        language=language,
        used_whisper=True,
    )
