"""Online Whisper transcription service and bilingual symptom keyword extractor.

When `WHISPER_API_KEY` is configured, transcribes short audio clips via OpenAI
Whisper (`whisper-1`) and maps the Bangla/English transcript to canonical
Outpost symptom card IDs. Raises `WhisperNotConfiguredError` when no API key is
configured so callers receive an explicit `503 Service Unavailable`.
"""

from __future__ import annotations

import io
import os
from dataclasses import dataclass
from typing import Optional

# Canonical bilingual keyword rules aligned with Flutter's `VoiceSymptomMapper`.
SYMPTOM_KEYWORD_MAP: dict[str, tuple[str, ...]] = {
    "fever": ("জ্বর", "গা গরম", "তাপমাত্রা", "fever", "temperature", "chills"),
    "breathing": (
        "কাশি",
        "শ্বাসকষ্ট",
        "শ্বাস নিতে কষ্ট",
        "দম বন্ধ",
        "গলা ব্যথা",
        "গলাব্যথা",
        "গলা",
        "সর্দি",
        "ঠান্ডা",
        "cough",
        "coughing",
        "breathing",
        "shortness of breath",
        "dyspnea",
        "sore throat",
        "throat",
        "cold",
    ),
    "chest_pain": (
        "বুকে ব্যথা",
        "বুকে চাপ",
        "বুক ব্যথা",
        "chest pain",
        "chest tightness",
        "chest pressure",
    ),
    "bleeding": ("রক্তক্ষরণ", "রক্তপাত", "রক্ত", "bleeding", "blood", "hemorrhage"),
    "stomach": (
        "পেটে ব্যথা",
        "পেট ব্যথা",
        "পেটে যন্ত্রণা",
        "stomach",
        "abdominal pain",
        "belly pain",
    ),
    "headache": ("মাথা ব্যথা", "মাথাব্যথা", "headache", "migraine"),
    "diarrhea": (
        "বমি",
        "পাতলা পায়খানা",
        "ডায়রিয়া",
        "vomit",
        "vomiting",
        "diarrhea",
        "diarrhoea",
    ),
    "pregnancy": ("গর্ভ", "গর্ভবতী", "গর্ভকালীন", "pregnant", "pregnancy"),
    "injury": ("আঘাত", "কেটে গেছে", "পড়ে গেছে", "injury", "wound", "trauma", "cut"),
    "rash": ("ফুসকুড়ি", "চুলকানি", "র‍্যাশ", "rash", "hives"),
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


class WhisperNotConfiguredError(RuntimeError):
    """Raised when online Whisper transcription is requested without an API key."""


@dataclass(frozen=True)
class TranscribeOutcome:
    """Result of transcribing an audio clip and extracting symptom IDs."""

    transcript: str
    symptom_ids: list[str]
    language: str
    used_whisper: bool


def extract_symptom_ids(transcript: str) -> list[str]:
    """Extracts unique canonical Outpost symptom IDs from a Bangla or English transcript."""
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
