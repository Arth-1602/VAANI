"""Pydantic schemas for the VAANI translation API."""

from pydantic import BaseModel, Field, field_validator, model_validator

SUPPORTED_LANGUAGE_CODES = {"hi", "en"}


class TranslateRequest(BaseModel):
    """Request payload for POST /api/translate."""

    text: str = Field(..., min_length=1, max_length=2000, description="Source text to translate")
    source_language: str = Field(..., description="ISO 639-1 source language code ('hi' or 'en')")
    target_language: str = Field(..., description="ISO 639-1 target language code ('hi' or 'en')")

    @field_validator("text")
    @classmethod
    def validate_non_empty_text(cls, value: str) -> str:
        """Ensure text is not blank whitespace."""
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Text to translate must not be empty or whitespace.")
        return cleaned

    @field_validator("source_language", "target_language")
    @classmethod
    def normalize_language_code(cls, value: str) -> str:
        """Normalize language codes to lowercase."""
        return value.strip().lower()

    @model_validator(mode="after")
    def validate_language_pair(self) -> "TranslateRequest":
        """Ensure source and target languages are supported and distinct."""
        if self.source_language not in SUPPORTED_LANGUAGE_CODES:
            raise ValueError(
                f"Unsupported source language '{self.source_language}'. "
                f"Supported languages: {sorted(SUPPORTED_LANGUAGE_CODES)}."
            )
        if self.target_language not in SUPPORTED_LANGUAGE_CODES:
            raise ValueError(
                f"Unsupported target language '{self.target_language}'. "
                f"Supported languages: {sorted(SUPPORTED_LANGUAGE_CODES)}."
            )
        if self.source_language == self.target_language:
            raise ValueError("Source and target languages must be different.")
        return self


class TranslateResponse(BaseModel):
    """Structured response payload for POST /api/translate."""

    original_text: str
    translated_text: str
    source_language: str
    target_language: str
    provider: str

