"""Integration tests covering categories, expenses, budgets, analytics, and CSV export."""

from __future__ import annotations

from collections.abc import Generator
import os
from pathlib import Path

os.environ.setdefault("DATABASE_URL", "sqlite:///:memory:")

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import Session, sessionmaker

from app.database import Base, get_db
from app.main import app
from app.seed import seed_categories


@pytest.fixture()
def client(tmp_path: Path) -> Generator[TestClient, None, None]:
    db_file = tmp_path / "test_expenses.db"
    engine = create_engine(
        f"sqlite:///{db_file.as_posix()}",
        connect_args={"check_same_thread": False},
        future=True,
    )

    @event.listens_for(engine, "connect")
    def _enable_fk(dbapi_connection, _connection_record) -> None:
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    TestingSessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)
    Base.metadata.create_all(bind=engine)
    with TestingSessionLocal() as db:
        seed_categories(db)

    def _override_get_db() -> Generator[Session, None, None]:
        db = TestingSessionLocal()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = _override_get_db
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    engine.dispose()


def _find_category(client: TestClient, name: str, tx_type: str = "expense") -> int:
    resp = client.get("/api/categories", params={"type": tx_type})
    assert resp.status_code == 200
    for cat in resp.json():
        if cat["name"] == name:
            return cat["id"]
    raise AssertionError(f"Category {name} ({tx_type}) not found")


def test_health_check(client: TestClient) -> None:
    resp = client.get("/api/health")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok"}


def test_category_crud_and_conflict(client: TestClient) -> None:
    create = client.post(
        "/api/categories",
        json={"name": "Pets", "type": "expense", "icon": "pets", "color": "#14b8a6"},
    )
    assert create.status_code == 201
    created = create.json()
    assert created["color"] == "#14B8A6"

    dup = client.post(
        "/api/categories",
        json={"name": "pets", "type": "expense", "icon": "pets", "color": "#14B8A6"},
    )
    assert dup.status_code == 409

    delete = client.delete(f"/api/categories/{created['id']}")
    assert delete.status_code == 204


def test_expense_crud_filter_and_csv(client: TestClient) -> None:
    food_id = _find_category(client, "Food & Dining", "expense")
    salary_id = _find_category(client, "Salary", "income")

    # Mismatched category type rejected
    bad = client.post(
        "/api/expenses",
        json={
            "title": "Oops",
            "amount": 20.0,
            "type": "income",
            "category_id": food_id,
            "date": "2026-12-05",
            "payment_method": "Cash",
        },
    )
    assert bad.status_code == 400

    exp = client.post(
        "/api/expenses",
        json={
            "title": "Sushi Dinner",
            "amount": 48.5,
            "type": "expense",
            "category_id": food_id,
            "date": "2026-12-10",
            "payment_method": "Card",
            "notes": "Team celebration",
        },
    )
    assert exp.status_code == 201
    exp_id = exp.json()["id"]
    assert exp.json()["category_name"] == "Food & Dining"

    inc = client.post(
        "/api/expenses",
        json={
            "title": "December Salary",
            "amount": 4000.0,
            "type": "income",
            "category_id": salary_id,
            "date": "2026-12-01",
            "payment_method": "Bank Transfer",
        },
    )
    assert inc.status_code == 201

    # Filter & search
    listed = client.get("/api/expenses", params={"month": "2026-12", "search": "Sushi"})
    assert listed.status_code == 200
    body = listed.json()
    assert body["total"] == 1
    assert body["items"][0]["id"] == exp_id

    # Update
    updated = client.put(
        f"/api/expenses/{exp_id}",
        json={"title": "Ramen Dinner", "amount": 32.0},
    )
    assert updated.status_code == 200
    assert updated.json()["title"] == "Ramen Dinner"
    assert updated.json()["amount"] == 32.0

    # Category in use cannot be deleted
    in_use = client.delete(f"/api/categories/{food_id}")
    assert in_use.status_code == 409

    # CSV export
    csv_resp = client.get("/api/expenses/export/csv", params={"month": "2026-12"})
    assert csv_resp.status_code == 200
    assert "text/csv" in csv_resp.headers["content-type"]
    assert "Ramen Dinner" in csv_resp.text
    assert "December Salary" in csv_resp.text

    # Delete
    deleted = client.delete(f"/api/expenses/{exp_id}")
    assert deleted.status_code == 204
    missing = client.get(f"/api/expenses/{exp_id}")
    assert missing.status_code == 404


def test_budgets_and_analytics_summary(client: TestClient) -> None:
    food_id = _find_category(client, "Food & Dining", "expense")
    salary_id = _find_category(client, "Salary", "income")

    client.post(
        "/api/expenses",
        json={
            "title": "Paycheck",
            "amount": 3000,
            "type": "income",
            "category_id": salary_id,
            "date": "2026-12-01",
            "payment_method": "Bank Transfer",
        },
    )
    client.post(
        "/api/expenses",
        json={
            "title": "Brunch",
            "amount": 120,
            "type": "expense",
            "category_id": food_id,
            "date": "2026-12-04",
            "payment_method": "Card",
        },
    )

    # Upsert overall budget twice (verifies NULL uniqueness handling in SQLite)
    b1 = client.put("/api/budgets", json={"month": "2026-12", "category_id": None, "limit_amount": 1000})
    assert b1.status_code == 200
    b2 = client.put("/api/budgets", json={"month": "2026-12", "category_id": None, "limit_amount": 1200})
    assert b2.status_code == 200
    assert b2.json()["id"] == b1.json()["id"]
    assert b2.json()["limit_amount"] == 1200.0

    # Category budget
    cb = client.put("/api/budgets", json={"month": "2026-12", "category_id": food_id, "limit_amount": 200})
    assert cb.status_code == 200
    assert cb.json()["spent"] == 120.0
    assert cb.json()["percent_used"] == 60.0

    budgets = client.get("/api/budgets", params={"month": "2026-12"})
    assert budgets.status_code == 200
    assert len(budgets.json()) == 2
    assert budgets.json()[0]["category_id"] is None  # Overall first

    summary = client.get("/api/analytics/summary", params={"month": "2026-12", "months": 6})
    assert summary.status_code == 200
    data = summary.json()
    assert data["total_income"] == 3000.0
    assert data["total_expense"] == 120.0
    assert data["net_balance"] == 2880.0
    assert data["overall_budget"] == 1200.0
    assert data["budget_remaining"] == 1080.0
    assert data["budget_percent_used"] == 10.0
    assert len(data["category_breakdown"]) == 1
    assert data["category_breakdown"][0]["percentage"] == 100.0
    assert len(data["monthly_trend"]) == 6


def test_seed_endpoint_idempotent(client: TestClient) -> None:
    first = client.post("/api/seed")
    assert first.status_code == 200
    assert first.json()["expenses_created"] > 0

    second = client.post("/api/seed")
    assert second.status_code == 200
    assert second.json()["expenses_created"] == 0
