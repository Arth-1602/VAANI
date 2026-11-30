"""Translation API routes."""

from fastapi import APIRouter, Depends, HTTPException, status

from app.core.config import Settings, get_settings
from app.models.translation import TranslateRequest, TranslateResponse
from app.services.translation import (
    TranslationConfigurationError,
    TranslationNetworkError,
    TranslationProviderError,
    TranslationTimeoutError,
    UnsupportedLanguageError,
)
from app.services.translation.service import TranslationService

router = APIRouter(prefix="/api", tags=["translation"])


def get_translation_service(
    settings: Settings = Depends(get_settings),
) -> TranslationService:
    """Dependency factory for TranslationService."""
    try:
        return TranslationService.from_settings(settings)
    except TranslationConfigurationError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc


@router.post(
    "/translate",
    response_model=TranslateResponse,
    summary="Translate text between Hindi and English",
)
async def translate_text(
    payload: TranslateRequest,
    service: TranslationService = Depends(get_translation_service),
) -> TranslateResponse:
    """Translate text between Hindi ('hi') and English ('en')."""
    try:
        result = await service.translate(
            text=payload.text,
            source_language=payload.source_language,
            target_language=payload.target_language,
        )
    except UnsupportedLanguageError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(exc),
        ) from exc
    except TranslationConfigurationError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc
    except TranslationTimeoutError as exc:
        raise HTTPException(
            status_code=status.HTTP_504_GATEWAY_TIMEOUT,
            detail=str(exc),
        ) from exc
    except TranslationNetworkError as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=str(exc),
        ) from exc
    except TranslationProviderError as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=str(exc),
        ) from exc

    return TranslateResponse(
        original_text=result.original_text,
        translated_text=result.translated_text,
        source_language=result.source_language,
        target_language=result.target_language,
        provider=result.provider,
    )

