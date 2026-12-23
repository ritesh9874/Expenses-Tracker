"""Database configuration and SQLAlchemy session management."""

from __future__ import annotations

import os
from collections.abc import Generator
from pathlib import Path
from urllib.parse import quote, quote_plus

from dotenv import load_dotenv
from sqlalchemy import create_engine, event
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")

DEFAULT_DB_PATH = BASE_DIR / "expenses.db"


def _resolve_database_url() -> str:
    explicit_url = os.getenv("DATABASE_URL", "").strip()
    if explicit_url:
        return explicit_url

    db_password = os.getenv("DB_PASSWORD", "").strip()
    if db_password and db_password != "YOUR_PASSWORD":
        db_user = os.getenv("DB_USER", "postgres").strip() or "postgres"
        db_host = os.getenv("DB_HOST", "localhost").strip() or "localhost"
        db_port = os.getenv("DB_PORT", "5432").strip() or "5432"
        db_name = os.getenv("DB_NAME", "Expenses Tracker").strip() or "Expenses Tracker"
        return (
            f"postgresql+psycopg://{quote_plus(db_user)}:{quote_plus(db_password)}"
            f"@{db_host}:{db_port}/{quote(db_name, safe='')}"
        )

    if os.getenv("VERCEL"):
        return "sqlite:////tmp/expenses.db"

    return f"sqlite:///{DEFAULT_DB_PATH.as_posix()}"


DATABASE_URL = _resolve_database_url()

is_sqlite = DATABASE_URL.startswith("sqlite")

engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if is_sqlite else {},
    pool_pre_ping=not is_sqlite,
    future=True,
)

if is_sqlite:
    @event.listens_for(engine, "connect")
    def _set_sqlite_pragma(dbapi_connection, _connection_record) -> None:
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()


SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)


class Base(DeclarativeBase):
    """Base class for all SQLAlchemy ORM models."""


def get_db() -> Generator[Session, None, None]:
    """Yield a database session per request and ensure cleanup."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
