"""FastAPI `/transcribe` router for online Bangla voice-to-symptom extraction."""

from __future__ import annotations

from fastapi import APIRouter, File, Form, HTTPException, UploadFile, status
from pydantic import BaseModel

from app.services.whisper import WhisperNotConfiguredError, transcribe_audio

router = APIRouter(tags=["transcribe"])

MAX_AUDIO_BYTES = 10 * 1024 * 1024  # 10 MB safety cap for short voice clips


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
) -> TranscribeResponse:
    """Accepts a short audio upload and returns transcript + extracted symptom IDs."""
    audio_bytes = await file.read()
    if not audio_bytes:
        raise HTTPException(status_code=400, detail="Uploaded audio file is empty.")
    if len(audio_bytes) > MAX_AUDIO_BYTES:
        raise HTTPException(status_code=413, detail="Audio file exceeds 10 MB limit.")

    try:
        outcome = transcribe_audio(
            audio_bytes=audio_bytes,
            filename=file.filename or "audio.wav",
            language=language,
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
