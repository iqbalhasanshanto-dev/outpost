"""Online Whisper transcription service and bilingual symptom keyword extractor.

When `WHISPER_API_KEY` is configured, transcribes short audio clips via OpenAI
Whisper (`whisper-1`) and maps the Bangla/English transcript to standardized
Outpost / MeSH symptom IDs. Falls back cleanly when no API key is set.
"""

from __future__ import annotations

import io
import os
from dataclasses import dataclass
from typing import Optional

# Bilingual keyword rules mapping spoken Bangla/English terms to symptom IDs.
SYMPTOM_KEYWORD_MAP: dict[str, tuple[str, ...]] = {
    "fever": ("জ্বর", "গা গরম", "fever", "temperature", "chills"),
    "cough": ("কাশি", "cough", "coughing"),
    "breathing": ("শ্বাসকষ্ট", "শ্বাস নিতে কষ্ট", "দম বন্ধ", "breathing", "shortness of breath", "dyspnea"),
    "chest_pain": ("বুকে ব্যথা", "বুকে চাপ", "chest pain", "chest tightness"),
    "bleeding": ("রক্তক্ষরণ", "রক্তপাত", "রক্ত", "bleeding", "blood", "hemorrhage"),
    "stomach": ("পেটে ব্যথা", "পেট ব্যথা", "stomach", "abdominal pain", "belly pain"),
    "headache": ("মাথা ব্যথা", "মাথাব্যথা", "headache", "migraine"),
    "vomiting_diarrhea": ("বমি", "পাতলা পায়খানা", "ডায়রিয়া", "vomit", "vomiting", "diarrhea", "diarrhoea"),
    "pregnancy": ("গর্ভ", "গর্ভবতী", "গর্ভকালীন", "pregnant", "pregnancy"),
    "injury": ("আঘাত", "কেটে গেছে", "পড়ে গেছে", "injury", "wound", "trauma", "cut"),
    "rash": ("ফুসকুড়ি", "চুলকানি", "rash", "hives"),
    "dizziness": ("মাথা ঘোরা", "অজ্ঞান", "dizzy", "dizziness", "faint", "fainting"),
}


@dataclass(frozen=True)
class TranscribeOutcome:
    """Result of transcribing an audio clip and extracting symptom IDs."""

    transcript: str
    symptom_ids: list[str]
    language: str
    used_whisper: bool


def extract_symptom_ids(transcript: str) -> list[str]:
    """Extracts unique Outpost symptom IDs from a Bangla or English transcript."""
    lowered = transcript.lower()
    matched: list[str] = []
    for symptom_id, keywords in SYMPTOM_KEYWORD_MAP.items():
        if any(kw in lowered for kw in keywords):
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

    Falls back to a deterministic message when offline/unconfigured so tests
    and no-key demos never crash.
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
        fallback_text = (
            "অনলাইন ভয়েস ট্রান্সক্রিপশন কী কনফিগার করা নেই; লক্ষণ তালিকা থেকে বেছে নিন।"
            if language == "bn"
            else "Whisper API key not configured; please select symptoms from the grid."
        )
        return TranscribeOutcome(
            transcript=fallback_text,
            symptom_ids=[],
            language=language,
            used_whisper=False,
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
