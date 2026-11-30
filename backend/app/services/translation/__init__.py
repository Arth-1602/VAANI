"""Translation provider abstractions and domain exceptions."""

from abc import ABC, abstractmethod
from dataclasses import dataclass


class TranslationError(Exception):
    """Base exception for translation pipeline failures."""


class UnsupportedLanguageError(TranslationError):
    """Raised when a requested language pair is not supported."""


class TranslationConfigurationError(TranslationError):
    """Raised when required provider credentials or model dependencies are missing."""


class TranslationTimeoutError(TranslationError):
    """Raised when an upstream translation provider times out."""


class TranslationNetworkError(TranslationError):
    """Raised when a network failure prevents reaching the translation provider."""


class TranslationProviderError(TranslationError):
    """Raised when the translation provider returns an invalid or error response."""


@dataclass(frozen=True)
class TranslationResult:
    """Normalized result returned by any TranslationProvider."""

    original_text: str
    translated_text: str
    source_language: str
    target_language: str
    provider: str


class TranslationProvider(ABC):
    """Abstract interface for Hindi-English translation providers."""

    @property
    @abstractmethod
    def provider_name(self) -> str:
        """Return unique identifier for this provider."""

    @abstractmethod
    async def translate(
        self,
        text: str,
        source_language: str,
        target_language: str,
    ) -> TranslationResult:
        """Translate text from source_language to target_language."""

