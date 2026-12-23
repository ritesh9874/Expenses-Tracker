"""Default categories and optional demo data seeding."""

from __future__ import annotations

import calendar
from datetime import date
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models import Budget, Category, Expense

DEFAULT_CATEGORIES: list[dict[str, str]] = [
    # Expense categories
    {"name": "Food & Dining", "type": "expense", "icon": "restaurant", "color": "#EA580C"},
    {"name": "Groceries", "type": "expense", "icon": "shopping_basket", "color": "#16A34A"},
    {"name": "Transport", "type": "expense", "icon": "directions_car", "color": "#2563EB"},
    {"name": "Shopping", "type": "expense", "icon": "shopping_bag", "color": "#9333EA"},
    {"name": "Bills & Utilities", "type": "expense", "icon": "receipt_long", "color": "#DC2626"},
    {"name": "Entertainment", "type": "expense", "icon": "movie", "color": "#DB2777"},
    {"name": "Health", "type": "expense", "icon": "medical_services", "color": "#0891B2"},
    {"name": "Education", "type": "expense", "icon": "school", "color": "#4F46E5"},
    {"name": "Travel", "type": "expense", "icon": "flight", "color": "#0D9488"},
    {"name": "Rent", "type": "expense", "icon": "home", "color": "#B45309"},
    # Income categories
    {"name": "Salary", "type": "income", "icon": "payments", "color": "#059669"},
    {"name": "Freelance", "type": "income", "icon": "laptop_mac", "color": "#0284C7"},
    {"name": "Investments", "type": "income", "icon": "trending_up", "color": "#7C3AED"},
    {"name": "Other Income", "type": "income", "icon": "account_balance_wallet", "color": "#0F766E"},
]


def _shift_month(year: int, month: int, delta: int) -> tuple[int, int]:
    total = year * 12 + (month - 1) + delta
    return total // 12, (total % 12) + 1


def _safe_date(year: int, month: int, day: int) -> date:
    last_day = calendar.monthrange(year, month)[1]
    return date(year, month, min(day, last_day))


def seed_categories(db: Session) -> int:
    """Insert missing default categories and return count created."""
    existing = {
        (row.name.lower(), row.type)
        for row in db.execute(select(Category)).scalars().all()
    }
    created = 0
    for item in DEFAULT_CATEGORIES:
        key = (item["name"].lower(), item["type"])
        if key not in existing:
            db.add(Category(**item))
            created += 1
    if created:
        db.commit()
    return created


def seed_demo_data(db: Session, *, only_if_empty: bool = True) -> dict[str, int]:
    """Populate realistic sample expenses, income, and budgets."""
    categories_created = seed_categories(db)
    expense_count = db.execute(select(func.count(Expense.id))).scalar_one()

    if only_if_empty and expense_count > 0:
        return {
            "categories_created": categories_created,
            "expenses_created": 0,
            "budgets_created": 0,
        }

    cats = {
        (c.name, c.type): c.id
        for c in db.execute(select(Category)).scalars().all()
    }
    today = date.today()
    sample_entries: list[Expense] = []

    for offset in (-3, -2, -1, 0):
        yr, mo = _shift_month(today.year, today.month, offset)
        month_factor = 1.0 + (offset * 0.04)

        def add_entry(
            title: str,
            amount: float,
            tx_type: str,
            cat_name: str,
            day: int,
            method: str,
            notes: str | None = None,
        ) -> None:
            cat_id = cats.get((cat_name, tx_type))
            if cat_id is None:
                return
            sample_entries.append(
                Expense(
                    title=title,
                    amount=Decimal(f"{amount:.2f}"),
                    type=tx_type,
                    category_id=cat_id,
                    date=_safe_date(yr, mo, day),
                    payment_method=method,
                    notes=notes,
                )
            )

        add_entry("Monthly Salary", 4200.00, "income", "Salary", 1, "Bank Transfer", "Primary paycheck")
        add_entry("Apartment Rent", 1350.00, "expense", "Rent", 2, "Bank Transfer")
        add_entry("Electricity & Internet", round(145.50 * month_factor, 2), "expense", "Bills & Utilities", 5, "Card")
        add_entry("Weekly Groceries", round(118.40 * month_factor, 2), "expense", "Groceries", 6, "Card")
        add_entry("Coffee & Lunch", round(28.75 * month_factor, 2), "expense", "Food & Dining", 8, "UPI")
        add_entry("Metro & Ride Share", round(64.20 * month_factor, 2), "expense", "Transport", 10, "Card")
        if offset % 2 == 0:
            add_entry("Freelance UI Project", 650.00, "income", "Freelance", 12, "Bank Transfer")
        add_entry("Gym & Pharmacy", round(72.00 * month_factor, 2), "expense", "Health", 14, "Card")
        add_entry("Streaming & Movie Night", round(46.90 * month_factor, 2), "expense", "Entertainment", 17, "Card")
        add_entry("Supermarket Restock", round(94.60 * month_factor, 2), "expense", "Groceries", 20, "Cash")
        add_entry("Weekend Dinner", round(78.30 * month_factor, 2), "expense", "Food & Dining", 22, "Card")
        add_entry("Clothing & Accessories", round(129.00 * month_factor, 2), "expense", "Shopping", 24, "Card")

    db.add_all(sample_entries)

    # Seed budgets for the current month if none exist yet
    current_month = f"{today.year:04d}-{today.month:02d}"
    existing_budgets = db.execute(
        select(Budget).where(Budget.month == current_month)
    ).scalars().all()
    budgets_created = 0
    if not existing_budgets:
        budget_specs: list[tuple[str | None, str]] = [
            (None, "2800.00"),
            ("Food & Dining", "350.00"),
            ("Groceries", "400.00"),
            ("Transport", "180.00"),
            ("Shopping", "250.00"),
            ("Entertainment", "120.00"),
        ]
        for cat_name, limit_str in budget_specs:
            cat_id = cats.get((cat_name, "expense")) if cat_name else None
            if cat_name is not None and cat_id is None:
                continue
            db.add(Budget(month=current_month, category_id=cat_id, limit_amount=Decimal(limit_str)))
            budgets_created += 1

    db.commit()
    return {
        "categories_created": categories_created,
        "expenses_created": len(sample_entries),
        "budgets_created": budgets_created,
    }
