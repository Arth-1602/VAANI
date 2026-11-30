"""Tests for POST /api/translate, input validation, and provider error handling."""

import httpx
from fastapi.testclient import TestClient

from app.api.translate import get_translation_service
from app.core.config import Settings
from app.main import app
from app.services.translation.bhashini import BhashiniTranslationProvider
from app.services.translation.service import TranslationService


def _settings_without_creds(provider: str = "bhashini") -> Settings:
    return Settings(
        translation_provider=provider,
        bhashini_user_id="",
        bhashini_ulca_api_key="",
        bhashini_inference_api_key="",
    )


def test_translate_rejects_empty_and_unsupported_inputs() -> None:
    """Verify FastAPI validation rejects blank text, bad languages, and same-pair."""
    client = TestClient(app)

    empty_resp = client.post(
        "/api/translate",
        json={"text": "   ", "source_language": "hi", "target_language": "en"},
    )
    assert empty_resp.status_code == 422

    unsupported_resp = client.post(
        "/api/translate",
        json={"text": "Bonjour", "source_language": "fr", "target_language": "en"},
    )
    assert unsupported_resp.status_code == 422

    same_lang_resp = client.post(
        "/api/translate",
        json={"text": "Hello", "source_language": "en", "target_language": "en"},
    )
    assert same_lang_resp.status_code == 422


def test_translate_returns_503_when_bhashini_credentials_missing() -> None:
    """Verify missing credentials return 503 and never a fake translation."""
    app.dependency_overrides[get_translation_service] = lambda: (
        TranslationService.from_settings(_settings_without_creds("bhashini"))
    )
    try:
        client = TestClient(app)
        response = client.post(
            "/api/translate",
            json={
                "text": "नमस्ते",
                "source_language": "hi",
                "target_language": "en",
            },
        )
        assert response.status_code == 503
        assert "BHASHINI_USER_ID" in response.json()["detail"]
    finally:
        app.dependency_overrides.clear()


def test_translate_returns_503_when_indictrans2_dependencies_missing() -> None:
    """Verify IndicTrans2 returns 503 when local ML dependencies are absent."""
    app.dependency_overrides[get_translation_service] = lambda: (
        TranslationService.from_settings(_settings_without_creds("indictrans2"))
    )
    try:
        client = TestClient(app)
        response = client.post(
            "/api/translate",
            json={
                "text": "Hello",
                "source_language": "en",
                "target_language": "hi",
            },
        )
        assert response.status_code == 503
        assert "IndicTrans2" in response.json()["detail"]
    finally:
        app.dependency_overrides.clear()


def test_bhashini_mock_hindi_to_english_and_english_to_hindi() -> None:
    """Mock test: verify BHASHINI ULCA 2-step pipeline for hi->en and en->hi."""

    def handler(request: httpx.Request) -> httpx.Response:
        if "getModelsPipeline" in str(request.url):
            return httpx.Response(
                200,
                json={
                    "pipelineInferenceAPIEndPoint": {
                        "callbackUrl": "https://mock-bhashini.local/inference",
                        "inferenceApiKey": {
                            "name": "Authorization",
                            "value": "mock-inference-key",
                        },
                    },
                    "pipelineResponseConfig": [
                        {"config": [{"serviceId": "ai4bharat/indictrans-v2"}]}
                    ],
                },
            )

        body = request.read().decode("utf-8")
        if '"sourceLanguage":"hi"' in body or '"sourceLanguage": "hi"' in body:
            return httpx.Response(
                200,
                json={
                    "pipelineResponse": [
                        {"output": [{"target": "Hello, how are you?"}]}
                    ]
                },
            )
        return httpx.Response(
            200,
            json={
                "pipelineResponse": [
                    {"output": [{"target": "मैं ठीक हूँ, धन्यवाद।"}]}
                ]
            },
        )

    mock_client = httpx.AsyncClient(transport=httpx.MockTransport(handler))
    settings = Settings(
        translation_provider="bhashini",
        bhashini_user_id="test-user",
        bhashini_ulca_api_key="test-ulca-key",
        bhashini_inference_api_key="test-inf-key",
    )
    provider = BhashiniTranslationProvider(settings=settings, http_client=mock_client)
    app.dependency_overrides[get_translation_service] = lambda: TranslationService(
        provider=provider
    )

    try:
        client = TestClient(app)

        hi_to_en = client.post(
            "/api/translate",
            json={
                "text": "नमस्ते, आप कैसे हैं?",
                "source_language": "hi",
                "target_language": "en",
            },
        )
        assert hi_to_en.status_code == 200
        assert hi_to_en.json() == {
            "original_text": "नमस्ते, आप कैसे हैं?",
            "translated_text": "Hello, how are you?",
            "source_language": "hi",
            "target_language": "en",
            "provider": "bhashini",
        }

        en_to_hi = client.post(
            "/api/translate",
            json={
                "text": "I am fine, thank you.",
                "source_language": "en",
                "target_language": "hi",
            },
        )
        assert en_to_hi.status_code == 200
        assert en_to_hi.json() == {
            "original_text": "I am fine, thank you.",
            "translated_text": "मैं ठीक हूँ, धन्यवाद।",
            "source_language": "en",
            "target_language": "hi",
            "provider": "bhashini",
        }
    finally:
        app.dependency_overrides.clear()


def test_bhashini_mock_handles_timeout_and_network_errors() -> None:
    """Mock test: verify 504 on timeout and 502 on network error."""

    def timeout_handler(request: httpx.Request) -> httpx.Response:
        raise httpx.ReadTimeout("Simulated timeout", request=request)

    def network_handler(request: httpx.Request) -> httpx.Response:
        raise httpx.ConnectError("Simulated network failure", request=request)

    settings = Settings(
        translation_provider="bhashini",
        bhashini_user_id="test-user",
        bhashini_ulca_api_key="test-ulca-key",
        bhashini_inference_api_key="test-inf-key",
    )

    client = TestClient(app)

    try:
        timeout_provider = BhashiniTranslationProvider(
            settings=settings,
            http_client=httpx.AsyncClient(transport=httpx.MockTransport(timeout_handler)),
        )
        app.dependency_overrides[get_translation_service] = lambda: TranslationService(
            provider=timeout_provider
        )
        timeout_resp = client.post(
            "/api/translate",
            json={"text": "Hello", "source_language": "en", "target_language": "hi"},
        )
        assert timeout_resp.status_code == 504

        net_provider = BhashiniTranslationProvider(
            settings=settings,
            http_client=httpx.AsyncClient(transport=httpx.MockTransport(network_handler)),
        )
        app.dependency_overrides[get_translation_service] = lambda: TranslationService(
            provider=net_provider
        )
        net_resp = client.post(
            "/api/translate",
            json={"text": "Hello", "source_language": "en", "target_language": "hi"},
        )
        assert net_resp.status_code == 502
    finally:
        app.dependency_overrides.clear()

