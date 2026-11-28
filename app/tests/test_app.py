from fastapi.testclient import TestClient

from main import app

client = TestClient(app)


def test_healthz():
    assert client.get("/healthz").json() == {"status": "ok"}


def test_root_returns_version(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "1.2.3")
    assert client.get("/").json()["version"] == "1.2.3"


def test_error_injection(monkeypatch):
    monkeypatch.setenv("ERROR_RATE", "1")
    assert client.get("/").status_code == 500


def test_metrics_counts_requests(monkeypatch):
    monkeypatch.setenv("ERROR_RATE", "0")
    client.get("/")
    text = client.get("/metrics").text
    assert 'http_requests_total{method="GET",path="/",status="200"}' in text
