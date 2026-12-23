"""Expense and income CRUD, filtering, and CSV export routes."""

from __future__ import annotations

import calendar
import csv
import io
from datetime import date
from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from fastapi.responses import StreamingResponse
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.models import Category, Expense
from app.schemas import (
    ExpenseCreate,
    ExpenseListResponse,
    ExpenseOut,
    ExpenseUpdate,
    TransactionType,
    validate_month_str,
)

router = APIRouter(prefix="/api/expenses", tags=["expenses"])

SortOption = Literal["date_desc", "date_asc", "amount_desc", "amount_asc"]


def month_bounds(month_str: str) -> tuple[date, date]:
    validated = validate_month_str(month_str)
    year, month = int(validated[:4]), int(validated[5:7])
    last_day = calendar.monthrange(year, month)[1]
    return date(year, month, 1), date(year, month, last_day)


def _to_expense_out(expense: Expense) -> ExpenseOut:
    return ExpenseOut(
        id=expense.id,
        title=expense.title,
        amount=float(expense.amount),
        type=expense.type,  # type: ignore[arg-type]
        category_id=expense.category_id,
        category_name=expense.category.name,
        category_icon=expense.category.icon,
        category_color=expense.category.color,
        date=expense.date,
        payment_method=expense.payment_method,
        notes=expense.notes,
        created_at=expense.created_at,
        updated_at=expense.updated_at,
    )


def _apply_filters(
    stmt,
    *,
    search: Optional[str],
    category_id: Optional[int],
    tx_type: Optional[TransactionType],
    month: Optional[str],
    start_date: Optional[date],
    end_date: Optional[date],
):
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        stmt = stmt.where(
            or_(
                Expense.title.ilike(pattern),
                Expense.notes.ilike(pattern),
                Expense.payment_method.ilike(pattern),
            )
        )
    if category_id is not None:
        stmt = stmt.where(Expense.category_id == category_id)
    if tx_type is not None:
        stmt = stmt.where(Expense.type == tx_type)
    if month is not None:
        try:
            first_day, last_day = month_bounds(month)
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
        stmt = stmt.where(Expense.date >= first_day, Expense.date <= last_day)
    if start_date is not None:
        stmt = stmt.where(Expense.date >= start_date)
    if end_date is not None:
        stmt = stmt.where(Expense.date <= end_date)
    return stmt


def _apply_sort(stmt, sort: SortOption):
    if sort == "date_asc":
        return stmt.order_by(Expense.date.asc(), Expense.id.asc())
    if sort == "amount_desc":
        return stmt.order_by(Expense.amount.desc(), Expense.date.desc(), Expense.id.desc())
    if sort == "amount_asc":
        return stmt.order_by(Expense.amount.asc(), Expense.date.desc(), Expense.id.desc())
    return stmt.order_by(Expense.date.desc(), Expense.id.desc())


@router.get("", response_model=ExpenseListResponse)
def list_expenses(
    search: Optional[str] = Query(default=None),
    category_id: Optional[int] = Query(default=None),
    type: Optional[TransactionType] = Query(default=None),
    month: Optional[str] = Query(default=None),
    start_date: Optional[date] = Query(default=None),
    end_date: Optional[date] = Query(default=None),
    sort: SortOption = Query(default="date_desc"),
    limit: int = Query(default=100, ge=1, le=500),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
) -> ExpenseListResponse:
    base_stmt = select(Expense)
    base_stmt = _apply_filters(
        base_stmt,
        search=search,
        category_id=category_id,
        tx_type=type,
        month=month,
        start_date=start_date,
        end_date=end_date,
    )

    count_stmt = select(func.count()).select_from(base_stmt.subquery())
    total = db.execute(count_stmt).scalar_one()

    data_stmt = _apply_sort(
        base_stmt.options(joinedload(Expense.category)),
        sort,
    ).limit(limit).offset(offset)

    rows = db.execute(data_stmt).scalars().all()
    return ExpenseListResponse(items=[_to_expense_out(row) for row in rows], total=total)


@router.get("/export/csv")
def export_expenses_csv(
    search: Optional[str] = Query(default=None),
    category_id: Optional[int] = Query(default=None),
    type: Optional[TransactionType] = Query(default=None),
    month: Optional[str] = Query(default=None),
    start_date: Optional[date] = Query(default=None),
    end_date: Optional[date] = Query(default=None),
    sort: SortOption = Query(default="date_desc"),
    db: Session = Depends(get_db),
) -> StreamingResponse:
    stmt = select(Expense).options(joinedload(Expense.category))
    stmt = _apply_filters(
        stmt,
        search=search,
        category_id=category_id,
        tx_type=type,
        month=month,
        start_date=start_date,
        end_date=end_date,
    )
    stmt = _apply_sort(stmt, sort)
    rows = db.execute(stmt).scalars().all()

    buffer = io.StringIO()
    writer = csv.writer(buffer)
    writer.writerow(["ID", "Date", "Type", "Title", "Category", "Amount", "Payment Method", "Notes"])
    for row in rows:
        writer.writerow([
            row.id,
            row.date.isoformat(),
            row.type,
            row.title,
            row.category.name,
            f"{float(row.amount):.2f}",
            row.payment_method,
            row.notes or "",
        ])

    buffer.seek(0)
    filename = f"expenses_{month or 'all'}.csv"
    return StreamingResponse(
        iter([buffer.getvalue()]),
        media_type="text/csv",
        headers={"Content-Disposition": f'attachment; filename="{filename}"'},
    )


@router.get("/{expense_id}", response_model=ExpenseOut)
def get_expense(expense_id: int, db: Session = Depends(get_db)) -> ExpenseOut:
    expense = db.execute(
        select(Expense).options(joinedload(Expense.category)).where(Expense.id == expense_id)
    ).scalar_one_or_none()
    if expense is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Transaction not found.")
    return _to_expense_out(expense)


@router.post("", response_model=ExpenseOut, status_code=status.HTTP_201_CREATED)
def create_expense(payload: ExpenseCreate, db: Session = Depends(get_db)) -> ExpenseOut:
    category = db.get(Category, payload.category_id)
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found.")
    if category.type != payload.type:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Category '{category.name}' is for {category.type}, not {payload.type}.",
        )

    expense = Expense(
        title=payload.title,
        amount=payload.amount,
        type=payload.type,
        category_id=payload.category_id,
        date=payload.date,
        payment_method=payload.payment_method,
        notes=payload.notes.strip() if payload.notes and payload.notes.strip() else None,
    )
    db.add(expense)
    db.commit()
    db.refresh(expense)
    expense_with_cat = db.execute(
        select(Expense).options(joinedload(Expense.category)).where(Expense.id == expense.id)
    ).scalar_one()
    return _to_expense_out(expense_with_cat)


@router.put("/{expense_id}", response_model=ExpenseOut)
def update_expense(
    expense_id: int,
    payload: ExpenseUpdate,
    db: Session = Depends(get_db),
) -> ExpenseOut:
    expense = db.get(Expense, expense_id)
    if expense is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Transaction not found.")

    update_data = payload.model_dump(exclude_unset=True)
    new_type = update_data.get("type", expense.type)
    new_category_id = update_data.get("category_id", expense.category_id)

    category = db.get(Category, new_category_id)
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found.")
    if category.type != new_type:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Category '{category.name}' is for {category.type}, not {new_type}.",
        )

    for key, value in update_data.items():
        if key == "notes":
            setattr(expense, key, value.strip() if isinstance(value, str) and value.strip() else None)
        else:
            setattr(expense, key, value)

    db.commit()
    expense_with_cat = db.execute(
        select(Expense).options(joinedload(Expense.category)).where(Expense.id == expense_id)
    ).scalar_one()
    return _to_expense_out(expense_with_cat)


@router.delete("/{expense_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_expense(expense_id: int, db: Session = Depends(get_db)) -> Response:
    expense = db.get(Expense, expense_id)
    if expense is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Transaction not found.")
    db.delete(expense)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
