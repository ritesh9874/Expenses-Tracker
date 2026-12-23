"""FastAPI application entrypoint for the Expenses Tracker API."""

from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session

from app.database import Base, SessionLocal, engine, get_db
from app.routers import analytics, budgets, categories, expenses
from app.schemas import SeedResponse
from app.seed import seed_categories, seed_demo_data


@asynccontextmanager
async def lifespan(_app: FastAPI):
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        seed_categories(db)
    yield


app = FastAPI(
    title="Expenses Tracker API",
    version="1.0.0",
    description="REST API for tracking personal expenses, income, categories, budgets, and monthly analytics.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(categories.router)
app.include_router(expenses.router)
app.include_router(budgets.router)
app.include_router(analytics.router)


@app.get("/api/health", tags=["system"])
def health_check() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/api/seed", response_model=SeedResponse, tags=["system"])
def trigger_seed(
    force: bool = Query(default=False, description="Insert demo transactions even if data already exists."),
    db: Session = Depends(get_db),
) -> SeedResponse:
    counts = seed_demo_data(db, only_if_empty=not force)
    if counts["expenses_created"] == 0 and not force:
        message = "Database already contains transactions; no demo data added."
    else:
        message = f"Added {counts['expenses_created']} demo transactions and {counts['budgets_created']} budgets."
    return SeedResponse(
        categories_created=counts["categories_created"],
        expenses_created=counts["expenses_created"],
        budgets_created=counts["budgets_created"],
        message=message,
    )
