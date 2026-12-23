class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.color,
    required this.amount,
    required this.count,
    required this.percentage,
  });

  final int categoryId;
  final String name;
  final String icon;
  final String color;
  final double amount;
  final int count;
  final double percentage;

  factory CategoryBreakdownItem.fromJson(Map<String, dynamic> json) {
    return CategoryBreakdownItem(
      categoryId: (json['category_id'] as num).toInt(),
      name: json['name'] as String,
      icon: json['icon'] as String? ?? 'category',
      color: json['color'] as String? ?? '#0F766E',
      amount: (json['amount'] as num).toDouble(),
      count: (json['count'] as num).toInt(),
      percentage: (json['percentage'] as num).toDouble(),
    );
  }
}

class MonthlyTrendItem {
  const MonthlyTrendItem({
    required this.month,
    required this.label,
    required this.income,
    required this.expense,
  });

  final String month;
  final String label;
  final double income;
  final double expense;

  factory MonthlyTrendItem.fromJson(Map<String, dynamic> json) {
    return MonthlyTrendItem(
      month: json['month'] as String,
      label: json['label'] as String,
      income: (json['income'] as num).toDouble(),
      expense: (json['expense'] as num).toDouble(),
    );
  }
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.month,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.transactionCount,
    this.overallBudget,
    this.budgetRemaining,
    this.budgetPercentUsed,
    required this.categoryBreakdown,
    required this.monthlyTrend,
  });

  final String month;
  final double totalIncome;
  final double totalExpense;
  final double netBalance;
  final int transactionCount;
  final double? overallBudget;
  final double? budgetRemaining;
  final double? budgetPercentUsed;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<MonthlyTrendItem> monthlyTrend;

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummary(
      month: json['month'] as String,
      totalIncome: (json['total_income'] as num).toDouble(),
      totalExpense: (json['total_expense'] as num).toDouble(),
      netBalance: (json['net_balance'] as num).toDouble(),
      transactionCount: (json['transaction_count'] as num).toInt(),
      overallBudget: (json['overall_budget'] as num?)?.toDouble(),
      budgetRemaining: (json['budget_remaining'] as num?)?.toDouble(),
      budgetPercentUsed: (json['budget_percent_used'] as num?)?.toDouble(),
      categoryBreakdown: (json['category_breakdown'] as List<dynamic>)
          .map((e) => CategoryBreakdownItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      monthlyTrend: (json['monthly_trend'] as List<dynamic>)
          .map((e) => MonthlyTrendItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
