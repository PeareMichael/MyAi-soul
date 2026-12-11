import pytest

pytest.importorskip("fastapi")
from fastapi.testclient import TestClient
from soul.webapp import app

client = TestClient(app)


def test_status_reports_beta_version():
    response = client.get("/api/status")
    assert response.status_code == 200
    assert response.json()["version"] == "0.02"
    assert response.json()["orientation_total"] == 10
    assert "demo" not in response.json()["model"].lower()


def test_homepage_serves_mobile_interface():
    response = client.get("/")
    assert response.status_code == 200
    assert "MyAI" in response.text
    assert 'name="viewport"' in response.text


def test_api_rejects_blank_orientation_answer():
    response = client.post("/api/orientation", json={"key": "kindness", "answer": " "})
    assert response.status_code == 400
