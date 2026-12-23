class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.month,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.limitAmount,
    required this.spent,
    required this.remaining,
    required this.percentUsed,
  });

  final int id;
  final String month;
  final int? categoryId;
  final String categoryName;
  final String categoryIcon;
  final String categoryColor;
  final double limitAmount;
  final double spent;
  final double remaining;
  final double percentUsed;

  bool get isOverall => categoryId == null;
  bool get isExceeded => spent > limitAmount;

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: (json['id'] as num).toInt(),
      month: json['month'] as String,
      categoryId: json['category_id'] == null ? null : (json['category_id'] as num).toInt(),
      categoryName: json['category_name'] as String,
      categoryIcon: json['category_icon'] as String? ?? 'account_balance_wallet',
      categoryColor: json['category_color'] as String? ?? '#0F766E',
      limitAmount: (json['limit_amount'] as num).toDouble(),
      spent: (json['spent'] as num).toDouble(),
      remaining: (json['remaining'] as num).toDouble(),
      percentUsed: (json['percent_used'] as num).toDouble(),
    );
  }
}
