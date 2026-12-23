"""Dashboard analytics and summary routes."""

from __future__ import annotations

import calendar
from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Budget, Category, Expense
from app.routers.expenses import month_bounds
from app.schemas import AnalyticsSummaryOut, CategoryBreakdownItem, MonthlyTrendItem

router = APIRouter(prefix="/api/analytics", tags=["analytics"])


def _shift_month(year: int, month: int, delta: int) -> tuple[int, int]:
    total = year * 12 + (month - 1) + delta
    return total // 12, (total % 12) + 1


@router.get("/summary", response_model=AnalyticsSummaryOut)
def get_summary(
    month: Optional[str] = Query(default=None),
    months: int = Query(default=6, ge=3, le=12),
    db: Session = Depends(get_db),
) -> AnalyticsSummaryOut:
    if month is None:
        today = date.today()
        target_month = f"{today.year:04d}-{today.month:02d}"
    else:
        target_month = month

    try:
        first_day, last_day = month_bounds(target_month)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    totals_rows = db.execute(
        select(
            Expense.type,
            func.coalesce(func.sum(Expense.amount), 0),
            func.count(Expense.id),
        )
        .where(Expense.date >= first_day, Expense.date <= last_day)
        .group_by(Expense.type)
    ).all()

    total_income = 0.0
    total_expense = 0.0
    transaction_count = 0
    for tx_type, amount_sum, cnt in totals_rows:
        transaction_count += int(cnt)
        if tx_type == "income":
            total_income = float(amount_sum)
        else:
            total_expense = float(amount_sum)

    net_balance = round(total_income - total_expense, 2)

    overall_budget_row = db.execute(
        select(Budget).where(Budget.month == target_month, Budget.category_id.is_(None))
    ).scalar_one_or_none()

    overall_budget: Optional[float] = None
    budget_remaining: Optional[float] = None
    budget_percent_used: Optional[float] = None
    if overall_budget_row is not None:
        overall_budget = float(overall_budget_row.limit_amount)
        budget_remaining = round(overall_budget - total_expense, 2)
        budget_percent_used = (
            round((total_expense / overall_budget) * 100, 1) if overall_budget > 0 else 0.0
        )

    breakdown_rows = db.execute(
        select(
            Category.id,
            Category.name,
            Category.icon,
            Category.color,
            func.coalesce(func.sum(Expense.amount), 0).label("total"),
            func.count(Expense.id).label("cnt"),
        )
        .join(Expense, Expense.category_id == Category.id)
        .where(
            Expense.type == "expense",
            Expense.date >= first_day,
            Expense.date <= last_day,
        )
        .group_by(Category.id, Category.name, Category.icon, Category.color)
        .order_by(func.sum(Expense.amount).desc())
    ).all()

    category_breakdown = [
        CategoryBreakdownItem(
            category_id=row.id,
            name=row.name,
            icon=row.icon,
            color=row.color,
            amount=round(float(row.total), 2),
            count=int(row.cnt),
            percentage=round((float(row.total) / total_expense) * 100, 1) if total_expense > 0 else 0.0,
        )
        for row in breakdown_rows
    ]

    # Build monthly trend ending at target_month
    target_year, target_mon = int(target_month[:4]), int(target_month[5:7])
    trend_months = [
        _shift_month(target_year, target_mon, delta)
        for delta in range(-(months - 1), 1)
    ]
    earliest_year, earliest_mon = trend_months[0]
    trend_start = date(earliest_year, earliest_mon, 1)

    trend_expenses = db.execute(
        select(Expense.date, Expense.type, Expense.amount).where(
            Expense.date >= trend_start,
            Expense.date <= last_day,
        )
    ).all()

    buckets: dict[str, dict[str, float]] = {
        f"{yr:04d}-{mo:02d}": {"income": 0.0, "expense": 0.0}
        for yr, mo in trend_months
    }
    for exp_date, tx_type, amount in trend_expenses:
        key = f"{exp_date.year:04d}-{exp_date.month:02d}"
        if key in buckets:
            buckets[key][tx_type] += float(amount)

    monthly_trend = [
        MonthlyTrendItem(
            month=f"{yr:04d}-{mo:02d}",
            label=calendar.month_abbr[mo],
            income=round(buckets[f"{yr:04d}-{mo:02d}"]["income"], 2),
            expense=round(buckets[f"{yr:04d}-{mo:02d}"]["expense"], 2),
        )
        for yr, mo in trend_months
    ]

    return AnalyticsSummaryOut(
        month=target_month,
        total_income=round(total_income, 2),
        total_expense=round(total_expense, 2),
        net_balance=net_balance,
        transaction_count=transaction_count,
        overall_budget=overall_budget,
        budget_remaining=budget_remaining,
        budget_percent_used=budget_percent_used,
        category_breakdown=category_breakdown,
        monthly_trend=monthly_trend,
    )
