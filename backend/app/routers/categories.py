"""Category management routes."""

from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Category, Expense
from app.schemas import CategoryCreate, CategoryOut, TransactionType

router = APIRouter(prefix="/api/categories", tags=["categories"])


@router.get("", response_model=list[CategoryOut])
def list_categories(
    type: Optional[TransactionType] = Query(default=None),
    db: Session = Depends(get_db),
) -> list[Category]:
    stmt = select(Category)
    if type is not None:
        stmt = stmt.where(Category.type == type)
    stmt = stmt.order_by(Category.type.asc(), Category.name.asc())
    return list(db.execute(stmt).scalars().all())


@router.post("", response_model=CategoryOut, status_code=status.HTTP_201_CREATED)
def create_category(payload: CategoryCreate, db: Session = Depends(get_db)) -> Category:
    existing = db.execute(
        select(Category).where(
            func.lower(Category.name) == payload.name.strip().lower(),
            Category.type == payload.type,
        )
    ).scalar_one_or_none()
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Category '{payload.name.strip()}' already exists for {payload.type}.",
        )

    category = Category(
        name=payload.name.strip(),
        type=payload.type,
        icon=payload.icon.strip(),
        color=payload.color,
    )
    db.add(category)
    db.commit()
    db.refresh(category)
    return category


@router.delete("/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_category(category_id: int, db: Session = Depends(get_db)) -> Response:
    category = db.get(Category, category_id)
    if category is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found.")

    usage_count = db.execute(
        select(func.count(Expense.id)).where(Expense.category_id == category_id)
    ).scalar_one()
    if usage_count > 0:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cannot delete category that is used by existing transactions.",
        )

    db.delete(category)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
