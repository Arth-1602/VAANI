"""BHASHINI ULCA translation provider implementation."""

from dataclasses import dataclass
from typing import Optional
import httpx

from app.core.config import Settings
from app.services.translation import (
    TranslationConfigurationError,
    TranslationNetworkError,
    TranslationProvider,
    TranslationProviderError,
    TranslationResult,
    TranslationTimeoutError,
    UnsupportedLanguageError,
)

ULCA_PIPELINE_CONFIG_URL = (
    "https://meity-auth.ulcacontrib.org/ulca/apis/v0/model/getModelsPipeline"
)
SUPPORTED_PAIRS = {("hi", "en"), ("en", "hi")}


@dataclass(frozen=True)
class _PipelineEndpoint:
    callback_url: str
    service_id: str
    auth_header_name: str
    auth_header_value: str


class BhashiniTranslationProvider(TranslationProvider):
    """Translation provider backed by Government of India BHASHINI ULCA APIs."""

    def __init__(
        self,
        settings: Settings,
        http_client: Optional[httpx.AsyncClient] = None,
    ) -> None:
        self._settings = settings
        self._external_client = http_client
        self._pipeline_cache: dict[tuple[str, str], _PipelineEndpoint] = {}

    @property
    def provider_name(self) -> str:
        return "bhashini"

    def _validate_credentials(self) -> None:
        missing: list[str] = []
        if not self._settings.bhashini_user_id.strip():
            missing.append("BHASHINI_USER_ID")
        if not self._settings.bhashini_ulca_api_key.strip():
            missing.append("BHASHINI_ULCA_API_KEY")
        if not self._settings.bhashini_inference_api_key.strip():
            missing.append("BHASHINI_INFERENCE_API_KEY")

        if missing:
            raise TranslationConfigurationError(
                "BHASHINI translation is not configured. Missing environment "
                f"variables: {', '.join(missing)}."
            )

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

        self._validate_credentials()

        if self._external_client is not None:
            return await self._execute_translation(
                self._external_client, text, source_language, target_language
            )

        async with httpx.AsyncClient(
            timeout=self._settings.translation_timeout_seconds
        ) as client:
            return await self._execute_translation(
                client, text, source_language, target_language
            )

    async def _execute_translation(
        self,
        client: httpx.AsyncClient,
        text: str,
        source_language: str,
        target_language: str,
    ) -> TranslationResult:
        endpoint = await self._resolve_pipeline(
            client, source_language, target_language
        )

        compute_payload = {
            "pipelineTasks": [
                {
                    "taskType": "translation",
                    "config": {
                        "language": {
                            "sourceLanguage": source_language,
                            "targetLanguage": target_language,
                        },
                        "serviceId": endpoint.service_id,
                    },
                }
            ],
            "inputData": {
                "input": [{"source": text}],
            },
        }
        headers = {
            "Content-Type": "application/json",
            endpoint.auth_header_name: endpoint.auth_header_value,
        }

        try:
            response = await client.post(
                endpoint.callback_url,
                json=compute_payload,
                headers=headers,
            )
        except httpx.TimeoutException as exc:
            raise TranslationTimeoutError(
                "BHASHINI translation request timed out."
            ) from exc
        except httpx.RequestError as exc:
            raise TranslationNetworkError(
                f"Network error contacting BHASHINI inference endpoint: {exc}"
            ) from exc

        if response.status_code != 200:
            raise TranslationProviderError(
                f"BHASHINI inference returned HTTP {response.status_code}."
            )

        data = response.json()
        try:
            translated_text = (
                data["pipelineResponse"][0]["output"][0]["target"].strip()
            )
        except (KeyError, IndexError, TypeError, AttributeError) as exc:
            raise TranslationProviderError(
                "BHASHINI returned an unexpected response structure."
            ) from exc

        if not translated_text:
            raise TranslationProviderError(
                "BHASHINI returned an empty translation."
            )

        return TranslationResult(
            original_text=text,
            translated_text=translated_text,
            source_language=source_language,
            target_language=target_language,
            provider=self.provider_name,
        )

    async def _resolve_pipeline(
        self,
        client: httpx.AsyncClient,
        source_language: str,
        target_language: str,
    ) -> _PipelineEndpoint:
        cache_key = (source_language, target_language)
        if cache_key in self._pipeline_cache:
            return self._pipeline_cache[cache_key]

        config_payload = {
            "pipelineTasks": [
                {
                    "taskType": "translation",
                    "config": {
                        "language": {
                            "sourceLanguage": source_language,
                            "targetLanguage": target_language,
                        }
                    },
                }
            ],
            "pipelineRequestConfig": {
                "pipelineId": self._settings.bhashini_pipeline_id,
            },
        }
        headers = {
            "userID": self._settings.bhashini_user_id,
            "ulcaApiKey": self._settings.bhashini_ulca_api_key,
            "Content-Type": "application/json",
        }

        try:
            response = await client.post(
                ULCA_PIPELINE_CONFIG_URL,
                json=config_payload,
                headers=headers,
            )
        except httpx.TimeoutException as exc:
            raise TranslationTimeoutError(
                "BHASHINI pipeline config request timed out."
            ) from exc
        except httpx.RequestError as exc:
            raise TranslationNetworkError(
                f"Network error contacting BHASHINI ULCA config endpoint: {exc}"
            ) from exc

        if response.status_code != 200:
            raise TranslationProviderError(
                f"BHASHINI pipeline config returned HTTP {response.status_code}."
            )

        data = response.json()
        try:
            api_endpoint = data["pipelineInferenceAPIEndPoint"]
            callback_url = api_endpoint["callbackUrl"]
            auth_key = api_endpoint["inferenceApiKey"]
            header_name = auth_key.get("name", "Authorization")
            header_value = (
                auth_key.get("value") or self._settings.bhashini_inference_api_key
            )
            service_id = data["pipelineResponseConfig"][0]["config"][0]["serviceId"]
        except (KeyError, IndexError, TypeError) as exc:
            raise TranslationProviderError(
                "BHASHINI pipeline config response was missing required fields."
            ) from exc

        endpoint = _PipelineEndpoint(
            callback_url=callback_url,
            service_id=service_id,
            auth_header_name=header_name,
            auth_header_value=header_value,
        )
        self._pipeline_cache[cache_key] = endpoint
        return endpoint
