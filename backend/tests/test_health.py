"""Tests for the VAANI backend health endpoint."""

from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health_check_returns_ok() -> None:
    """Verify GET /health returns HTTP 200 with expected structure."""
    response = client.get("/health")
    assert response.status_code == 200

    payload = response.json()
    assert payload["status"] == "ok"
    assert payload["app_name"] == "VAANI Backend"
    assert payload["version"] == "0.1.0"
    assert payload["supported_languages"] == ["hi", "en"]

