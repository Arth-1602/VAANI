"""Health and metadata response schemas."""

from pydantic import BaseModel


class HealthResponse(BaseModel):
    """Response schema for the backend health-check endpoint."""

    status: str
    app_name: str
    version: str
    environment: str
    supported_languages: list[str]

