"""Pydantic v2 schemas for API requests and responses."""

from __future__ import annotations

import re
from datetime import date, datetime
from decimal import Decimal
from typing import Literal, Optional

from pydantic import BaseModel, ConfigDict, Field, field_validator

TransactionType = Literal["expense", "income"]
MONTH_PATTERN = re.compile(r"^\d{4}-(0[1-9]|1[0-2])$")
HEX_COLOR_PATTERN = re.compile(r"^#[0-9A-Fa-f]{6}$")


def validate_month_str(value: str) -> str:
    if not MONTH_PATTERN.match(value):
        raise ValueError("month must be in YYYY-MM format")
    return value


class CategoryBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=60)
    type: TransactionType = "expense"
    icon: str = Field(default="category", min_length=1, max_length=40)
    color: str = Field(default="#0F766E")

    @field_validator("color")
    @classmethod
    def _validate_color(cls, value: str) -> str:
        if not HEX_COLOR_PATTERN.match(value):
            raise ValueError("color must be a 6-digit hex code like #0F766E")
        return value.upper()


class CategoryCreate(CategoryBase):
    pass


class CategoryOut(CategoryBase):
    id: int

    model_config = ConfigDict(from_attributes=True)


class ExpenseBase(BaseModel):
    title: str = Field(..., min_length=1, max_length=120)
    amount: Decimal = Field(..., gt=0, max_digits=12, decimal_places=2)
    type: TransactionType = "expense"
    category_id: int
    date: date
    payment_method: str = Field(default="Card", min_length=1, max_length=40)
    notes: Optional[str] = Field(default=None, max_length=1000)

    @field_validator("title", "payment_method")
    @classmethod
    def _strip_required(cls, value: str) -> str:
        stripped = value.strip()
        if not stripped:
            raise ValueError("field cannot be blank")
        return stripped


class ExpenseCreate(ExpenseBase):
    pass


class ExpenseUpdate(BaseModel):
    title: Optional[str] = Field(default=None, min_length=1, max_length=120)
    amount: Optional[Decimal] = Field(default=None, gt=0, max_digits=12, decimal_places=2)
    type: Optional[TransactionType] = None
    category_id: Optional[int] = None
    date: Optional[date] = None
    payment_method: Optional[str] = Field(default=None, min_length=1, max_length=40)
    notes: Optional[str] = Field(default=None, max_length=1000)

    @field_validator("title", "payment_method")
    @classmethod
    def _strip_optional(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return None
        stripped = value.strip()
        if not stripped:
            raise ValueError("field cannot be blank")
        return stripped


class ExpenseOut(BaseModel):
    id: int
    title: str
    amount: float
    type: TransactionType
    category_id: int
    category_name: str
    category_icon: str
    category_color: str
    date: date
    payment_method: str
    notes: Optional[str]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class ExpenseListResponse(BaseModel):
    items: list[ExpenseOut]
    total: int


class BudgetUpsert(BaseModel):
    month: str
    category_id: Optional[int] = None
    limit_amount: Decimal = Field(..., gt=0, max_digits=12, decimal_places=2)

    @field_validator("month")
    @classmethod
    def _validate_month(cls, value: str) -> str:
        return validate_month_str(value)


class BudgetOut(BaseModel):
    id: int
    month: str
    category_id: Optional[int]
    category_name: str
    category_icon: str
    category_color: str
    limit_amount: float
    spent: float
    remaining: float
    percent_used: float


class CategoryBreakdownItem(BaseModel):
    category_id: int
    name: str
    icon: str
    color: str
    amount: float
    count: int
    percentage: float


class MonthlyTrendItem(BaseModel):
    month: str
    label: str
    income: float
    expense: float


class AnalyticsSummaryOut(BaseModel):
    month: str
    total_income: float
    total_expense: float
    net_balance: float
    transaction_count: int
    overall_budget: Optional[float]
    budget_remaining: Optional[float]
    budget_percent_used: Optional[float]
    category_breakdown: list[CategoryBreakdownItem]
    monthly_trend: list[MonthlyTrendItem]


class SeedResponse(BaseModel):
    categories_created: int
    expenses_created: int
    budgets_created: int
    message: str
