"""Monthly budget routes."""

from __future__ import annotations

from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.models import Budget, Category, Expense
from app.routers.expenses import month_bounds
from app.schemas import BudgetOut, BudgetUpsert

router = APIRouter(prefix="/api/budgets", tags=["budgets"])


def _default_month() -> str:
    today = date.today()
    return f"{today.year:04d}-{today.month:02d}"


def _build_budget_out(budget: Budget, spent: float) -> BudgetOut:
    limit_val = float(budget.limit_amount)
    remaining = round(limit_val - spent, 2)
    pct = round((spent / limit_val) * 100, 1) if limit_val > 0 else 0.0
    if budget.category is None:
        return BudgetOut(
            id=budget.id,
            month=budget.month,
            category_id=None,
            category_name="Overall Monthly Budget",
            category_icon="account_balance_wallet",
            category_color="#0F766E",
            limit_amount=limit_val,
            spent=round(spent, 2),
            remaining=remaining,
            percent_used=pct,
        )
    return BudgetOut(
        id=budget.id,
        month=budget.month,
        category_id=budget.category_id,
        category_name=budget.category.name,
        category_icon=budget.category.icon,
        category_color=budget.category.color,
        limit_amount=limit_val,
        spent=round(spent, 2),
        remaining=remaining,
        percent_used=pct,
    )


@router.get("", response_model=list[BudgetOut])
def list_budgets(
    month: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
) -> list[BudgetOut]:
    target_month = month or _default_month()
    try:
        first_day, last_day = month_bounds(target_month)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    budgets = db.execute(
        select(Budget)
        .options(joinedload(Budget.category))
        .where(Budget.month == target_month)
    ).scalars().all()

    total_spent = float(
        db.execute(
            select(func.coalesce(func.sum(Expense.amount), 0)).where(
                Expense.type == "expense",
                Expense.date >= first_day,
                Expense.date <= last_day,
            )
        ).scalar_one()
    )

    spent_by_cat_rows = db.execute(
        select(Expense.category_id, func.coalesce(func.sum(Expense.amount), 0))
        .where(
            Expense.type == "expense",
            Expense.date >= first_day,
            Expense.date <= last_day,
        )
        .group_by(Expense.category_id)
    ).all()
    spent_by_cat = {cat_id: float(amount) for cat_id, amount in spent_by_cat_rows}

    result = [
        _build_budget_out(
            b,
            total_spent if b.category_id is None else spent_by_cat.get(b.category_id, 0.0),
        )
        for b in budgets
    ]
    # Keep overall budget first, then sort alphabetically by category name
    result.sort(key=lambda item: (0 if item.category_id is None else 1, item.category_name.lower()))
    return result


@router.put("", response_model=BudgetOut)
def upsert_budget(payload: BudgetUpsert, db: Session = Depends(get_db)) -> BudgetOut:
    if payload.category_id is not None:
        category = db.get(Category, payload.category_id)
        if category is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found.")
        if category.type != "expense":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Budgets can only be set for expense categories.",
            )
        existing = db.execute(
            select(Budget).where(
                Budget.month == payload.month,
                Budget.category_id == payload.category_id,
            )
        ).scalar_one_or_none()
    else:
        existing = db.execute(
            select(Budget).where(
                Budget.month == payload.month,
                Budget.category_id.is_(None),
            )
        ).scalar_one_or_none()

    if existing is None:
        budget = Budget(
            month=payload.month,
            category_id=payload.category_id,
            limit_amount=payload.limit_amount,
        )
        db.add(budget)
    else:
        budget = existing
        budget.limit_amount = payload.limit_amount

    db.commit()
    db.refresh(budget)

    first_day, last_day = month_bounds(payload.month)
    stmt = select(func.coalesce(func.sum(Expense.amount), 0)).where(
        Expense.type == "expense",
        Expense.date >= first_day,
        Expense.date <= last_day,
    )
    if budget.category_id is not None:
        stmt = stmt.where(Expense.category_id == budget.category_id)
    spent = float(db.execute(stmt).scalar_one())

    loaded = db.execute(
        select(Budget).options(joinedload(Budget.category)).where(Budget.id == budget.id)
    ).scalar_one()
    return _build_budget_out(loaded, spent)


@router.delete("/{budget_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_budget(budget_id: int, db: Session = Depends(get_db)) -> Response:
    budget = db.get(Budget, budget_id)
    if budget is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Budget not found.")
    db.delete(budget)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
