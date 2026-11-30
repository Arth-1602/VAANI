"""Translation service facade coordinating validation and provider execution."""

from app.core.config import Settings
from app.services.translation import (
    TranslationConfigurationError,
    TranslationProvider,
    TranslationProviderError,
    TranslationResult,
    UnsupportedLanguageError,
)
from app.services.translation.bhashini import BhashiniTranslationProvider
from app.services.translation.indictrans2 import IndicTrans2TranslationProvider

SUPPORTED_DIRECTIONS = {("hi", "en"), ("en", "hi")}


class TranslationService:
    """High-level service used by FastAPI routes to translate Hindi <-> English."""

    def __init__(self, provider: TranslationProvider) -> None:
        self._provider = provider

    @classmethod
    def from_settings(cls, settings: Settings) -> "TranslationService":
        """Build a TranslationService using the configured provider."""
        name = settings.translation_provider.strip().lower()
        if name == "bhashini":
            return cls(provider=BhashiniTranslationProvider(settings))
        if name == "indictrans2":
            return cls(provider=IndicTrans2TranslationProvider(settings))
        raise TranslationConfigurationError(
            f"Unknown TRANSLATION_PROVIDER '{settings.translation_provider}'. "
            "Expected 'bhashini' or 'indictrans2'."
        )

    async def translate(
        self,
        text: str,
        source_language: str,
        target_language: str,
    ) -> TranslationResult:
        """Validate input/output and delegate to the active provider."""
        cleaned_text = text.strip()
        src = source_language.strip().lower()
        tgt = target_language.strip().lower()

        if not cleaned_text:
            raise TranslationProviderError("Input text must not be empty.")
        if (src, tgt) not in SUPPORTED_DIRECTIONS:
            raise UnsupportedLanguageError(
                f"Unsupported translation direction: {src} -> {tgt}."
            )

        result = await self._provider.translate(cleaned_text, src, tgt)
        if not result.translated_text.strip():
            raise TranslationProviderError(
                "Translation provider returned an empty translation."
            )
        return result

