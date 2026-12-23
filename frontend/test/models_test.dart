import 'package:expenses_tracker/models/analytics.dart';
import 'package:expenses_tracker/models/budget.dart';
import 'package:expenses_tracker/models/category.dart';
import 'package:expenses_tracker/models/expense.dart';
import 'package:expenses_tracker/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CategoryModel parses JSON', () {
    final model = CategoryModel.fromJson({
      'id': 3,
      'name': 'Groceries',
      'type': 'expense',
      'icon': 'shopping_basket',
      'color': '#16A34A',
    });
    expect(model.id, 3);
    expect(model.isIncome, false);
    expect(model.color, '#16A34A');
  });

  test('ExpenseModel and ExpensePayload roundtrip fields', () {
    final expense = ExpenseModel.fromJson({
      'id': 11,
      'title': 'Dinner',
      'amount': 42.5,
      'type': 'expense',
      'category_id': 1,
      'category_name': 'Food & Dining',
      'category_icon': 'restaurant',
      'category_color': '#EA580C',
      'date': '2026-12-10',
      'payment_method': 'Card',
      'notes': 'With friends',
    });
    expect(expense.amount, 42.5);
    expect(expense.date, DateTime(2026, 12, 10));

    final payload = ExpensePayload(
      title: '  Coffee  ',
      amount: 4.75,
      type: 'expense',
      categoryId: 1,
      date: DateTime(2026, 12, 19),
      paymentMethod: 'UPI',
      notes: '  ',
    ).toJson();
    expect(payload['title'], 'Coffee');
    expect(payload['date'], '2026-12-19');
    expect(payload['notes'], isNull);
  });

  test('BudgetModel and AnalyticsSummary parse JSON', () {
    final budget = BudgetModel.fromJson({
      'id': 2,
      'month': '2026-12',
      'category_id': null,
      'category_name': 'Overall Monthly Budget',
      'category_icon': 'account_balance_wallet',
      'category_color': '#0F766E',
      'limit_amount': 2000,
      'spent': 500,
      'remaining': 1500,
      'percent_used': 25.0,
    });
    expect(budget.isOverall, true);
    expect(budget.isExceeded, false);

    final summary = AnalyticsSummary.fromJson({
      'month': '2026-12',
      'total_income': 4000,
      'total_expense': 500,
      'net_balance': 3500,
      'transaction_count': 4,
      'overall_budget': 2000,
      'budget_remaining': 1500,
      'budget_percent_used': 25.0,
      'category_breakdown': [
        {
          'category_id': 1,
          'name': 'Food & Dining',
          'icon': 'restaurant',
          'color': '#EA580C',
          'amount': 500,
          'count': 3,
          'percentage': 100.0,
        },
      ],
      'monthly_trend': [
        {'month': '2026-12', 'label': 'Dec', 'income': 4000, 'expense': 500},
      ],
    });
    expect(summary.netBalance, 3500.0);
    expect(summary.categoryBreakdown.single.name, 'Food & Dining');
    expect(summary.monthlyTrend.single.label, 'Dec');
  });

  test('AppFormatters formats currency and dates', () {
    expect(AppFormatters.currency(12345.6), '\$12,345.60');
    expect(AppFormatters.currency(-50, symbol: '₹'), '-₹50.00');
    expect(AppFormatters.monthKey(DateTime(2026, 3, 1)), '2026-03');
    expect(AppFormatters.compactCurrency(2400), '\$2.4k');
  });
}
