import pytest
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import main as app_module
from main import app


@pytest.fixture(autouse=True)
def reset_items():
    """Limpia la lista de items antes y después de cada test."""
    app_module.items.clear()
    yield
    app_module.items.clear()


@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client


def test_health_ok(client):
    """GET /health debe retornar 200 y status healthy."""
    response = client.get("/health")
    assert response.status_code == 200
    data = response.get_json()
    assert data["status"] == "healthy"


def test_get_items_empty(client):
    """GET /api/items debe retornar lista vacía inicialmente."""
    response = client.get("/api/items")
    assert response.status_code == 200
    data = response.get_json()
    assert "items" in data
    assert isinstance(data["items"], list)
    assert len(data["items"]) == 0


def test_create_item(client):
    """POST /api/items debe crear y retornar el item con id asignado."""
    response = client.post(
        "/api/items",
        json={"nombre": "item-test"},
        content_type="application/json",
    )
    assert response.status_code == 201
    data = response.get_json()
    assert data["item"]["nombre"] == "item-test"
    assert data["item"]["id"] == 1
