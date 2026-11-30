"""AI4Bharat IndicTrans2 local translation provider interface."""

from app.core.config import Settings
from app.services.translation import (
    TranslationConfigurationError,
    TranslationProvider,
    TranslationResult,
    UnsupportedLanguageError,
)

SUPPORTED_PAIRS = {("hi", "en"), ("en", "hi")}
MODEL_MAP = {
    ("en", "hi"): "ai4bharat/indictrans2-en-indic-dist-200M",
    ("hi", "en"): "ai4bharat/indictrans2-indic-en-dist-200M",
}


class IndicTrans2TranslationProvider(TranslationProvider):
    """Local open-source translation provider using AI4Bharat IndicTrans2 (MIT)."""

    def __init__(self, settings: Settings) -> None:
        self._settings = settings

    @property
    def provider_name(self) -> str:
        return "indictrans2"

    async def translate(
        self,
        text: str,
        source_language: str,
        target_language: str,
    ) -> TranslationResult:
        if (source_language, target_language) not in SUPPORTED_PAIRS:
            raise UnsupportedLanguageError(
                f"Unsupported translation direction: {source_language} -> {target_language}"
            )

        model_id = MODEL_MAP[(source_language, target_language)]
        try:
            import torch  # noqa: F401
            import transformers  # noqa: F401
        except ImportError as exc:
            raise TranslationConfigurationError(
                "IndicTrans2 local inference requires Python 3.10+, torch, "
                "transformers, IndicTransToolkit, and downloaded weights for "
                f"'{model_id}'. These are not installed in the current environment."
            ) from exc

        raise TranslationConfigurationError(
            f"IndicTrans2 model '{model_id}' is not loaded/downloaded yet."
        )

