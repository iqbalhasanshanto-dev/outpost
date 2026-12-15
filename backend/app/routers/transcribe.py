"""FastAPI `/transcribe` router for online Bangla voice-to-symptom extraction."""

from __future__ import annotations

from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from pydantic import BaseModel

from app.auth import require_device_or_clinician
from app.services.whisper import WhisperNotConfiguredError, transcribe_audio

router = APIRouter(tags=["transcribe"])

MAX_AUDIO_BYTES = 10 * 1024 * 1024  # 10 MB safety cap for short voice clips
ALLOWED_AUDIO_EXTENSIONS = {".wav", ".mp3", ".m4a", ".ogg", ".webm", ".flac", ".mp4"}


class TranscribeResponse(BaseModel):
    """Response payload for `POST /transcribe`."""

    transcript: str
    symptom_ids: list[str]
    language: str
    used_whisper: bool


@router.post("/transcribe", response_model=TranscribeResponse)
async def transcribe_voice(
    file: UploadFile = File(...),
    language: str = Form(default="bn"),
    _actor: dict[str, str] = Depends(require_device_or_clinician),
) -> TranscribeResponse:
    """Accepts a short audio upload and returns transcript + extracted symptom IDs."""
    safe_filename = Path(file.filename or "audio.wav").name
    ext = Path(safe_filename).suffix.lower()
    content_type = (file.content_type or "").lower()
    if ext not in ALLOWED_AUDIO_EXTENSIONS and not content_type.startswith("audio/"):
        raise HTTPException(
            status_code=400,
            detail="Unsupported file type. Please upload an audio clip.",
        )

    # Read at most MAX_AUDIO_BYTES + 1 bytes to prevent unbounded memory allocation.
    audio_bytes = await file.read(MAX_AUDIO_BYTES + 1)
    if not audio_bytes:
        raise HTTPException(status_code=400, detail="Uploaded audio file is empty.")
    if len(audio_bytes) > MAX_AUDIO_BYTES:
        raise HTTPException(status_code=413, detail="Audio file exceeds 10 MB limit.")

    try:
        outcome = transcribe_audio(
            audio_bytes=audio_bytes,
            filename=safe_filename,
            language=language if language in {"bn", "en"} else "bn",
        )
    except WhisperNotConfiguredError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc

    return TranscribeResponse(
        transcript=outcome.transcript,
        symptom_ids=outcome.symptom_ids,
        language=outcome.language,
        used_whisper=outcome.used_whisper,
    )
