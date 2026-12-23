-- PostgreSQL schema for the Expenses Tracker application
-- Matches backend/app/models.py exactly.
-- Compatible with PostgreSQL 12+ (including 15 and 19) and pgAdmin Query Tool.
-- Note: FastAPI also creates these tables and seeds default categories automatically on startup
-- once backend/.env has a valid PostgreSQL password.

CREATE TABLE IF NOT EXISTS categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(60) NOT NULL,
    type VARCHAR(16) NOT NULL DEFAULT 'expense' CHECK (type IN ('expense', 'income')),
    icon VARCHAR(40) NOT NULL DEFAULT 'category',
    color VARCHAR(16) NOT NULL DEFAULT '#0F766E',
    CONSTRAINT uq_category_name_type UNIQUE (name, type)
);

CREATE TABLE IF NOT EXISTS expenses (
    id SERIAL PRIMARY KEY,
    title VARCHAR(120) NOT NULL,
    amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    type VARCHAR(16) NOT NULL DEFAULT 'expense' CHECK (type IN ('expense', 'income')),
    category_id INTEGER NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    date DATE NOT NULL,
    payment_method VARCHAR(40) NOT NULL DEFAULT 'Card',
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS ix_expenses_category_id ON expenses (category_id);
CREATE INDEX IF NOT EXISTS ix_expenses_date ON expenses (date);

CREATE TABLE IF NOT EXISTS budgets (
    id SERIAL PRIMARY KEY,
    month VARCHAR(7) NOT NULL CHECK (month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
    category_id INTEGER REFERENCES categories(id) ON DELETE CASCADE,
    limit_amount NUMERIC(12, 2) NOT NULL CHECK (limit_amount > 0),
    CONSTRAINT uq_budget_month_category UNIQUE (month, category_id)
);

CREATE INDEX IF NOT EXISTS ix_budgets_month ON budgets (month);
CREATE INDEX IF NOT EXISTS ix_budgets_category_id ON budgets (category_id);

-- Enforce at most one overall monthly budget (where category_id IS NULL)
-- Works across all PostgreSQL versions without needing UNIQUE NULLS NOT DISTINCT
CREATE UNIQUE INDEX IF NOT EXISTS uq_budget_month_overall
    ON budgets (month)
    WHERE category_id IS NULL;

-- Default categories (safe to re-run)
INSERT INTO categories (name, type, icon, color) VALUES
    ('Food & Dining', 'expense', 'restaurant', '#EA580C'),
    ('Groceries', 'expense', 'shopping_basket', '#16A34A'),
    ('Transport', 'expense', 'directions_car', '#2563EB'),
    ('Shopping', 'expense', 'shopping_bag', '#9333EA'),
    ('Bills & Utilities', 'expense', 'receipt_long', '#DC2626'),
    ('Entertainment', 'expense', 'movie', '#DB2777'),
    ('Health', 'expense', 'medical_services', '#0891B2'),
    ('Education', 'expense', 'school', '#4F46E5'),
    ('Travel', 'expense', 'flight', '#0D9488'),
    ('Rent', 'expense', 'home', '#B45309'),
    ('Salary', 'income', 'payments', '#059669'),
    ('Freelance', 'income', 'laptop_mac', '#0284C7'),
    ('Investments', 'income', 'trending_up', '#7C3AED'),
    ('Other Income', 'income', 'account_balance_wallet', '#0F766E')
ON CONFLICT (name, type) DO NOTHING;
