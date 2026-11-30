"""Application settings loaded from environment variables."""

from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Typed runtime configuration for the VAANI FastAPI service."""

    app_name: str = "VAANI Backend"
    app_env: str = "development"
    app_version: str = "0.1.0"
    debug: bool = True
    host: str = "0.0.0.0"
    port: int = 8000
    allowed_origins: str = "http://localhost,http://127.0.0.1"
    supported_languages: str = "hi,en"

    # Translation provider settings
    translation_provider: str = "bhashini"
    translation_timeout_seconds: float = 15.0

    # BHASHINI ULCA credentials (loaded from environment / .env)
    bhashini_user_id: str = ""
    bhashini_ulca_api_key: str = ""
    bhashini_inference_api_key: str = ""
    bhashini_pipeline_id: str = "64392f96daac500b55c543cd"

    # Local IndicTrans2 settings
    indictrans2_device: str = "cpu"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @property
    def cors_origins(self) -> list[str]:
        """Return parsed list of allowed CORS origins."""
        return [o.strip() for o in self.allowed_origins.split(",") if o.strip()]

    @property
    def languages_list(self) -> list[str]:
        """Return parsed list of supported language codes."""
        return [lang.strip() for lang in self.supported_languages.split(",") if lang.strip()]


@lru_cache
def get_settings() -> Settings:
    """Return cached Settings instance."""
    return Settings()

