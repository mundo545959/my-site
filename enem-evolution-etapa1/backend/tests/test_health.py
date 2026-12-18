from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)

def test_health_endpoint():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "healthy"}

def test_root_identifies_non_official_service():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["name"] == "ENEM Evolution API"
