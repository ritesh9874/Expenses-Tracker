class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.date,
    required this.paymentMethod,
    this.notes,
  });

  final int id;
  final String title;
  final double amount;
  final String type; // 'expense' | 'income'
  final int categoryId;
  final String categoryName;
  final String categoryIcon;
  final String categoryColor;
  final DateTime date;
  final String paymentMethod;
  final String? notes;

  bool get isIncome => type == 'income';

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      categoryId: (json['category_id'] as num).toInt(),
      categoryName: json['category_name'] as String? ?? 'Other',
      categoryIcon: json['category_icon'] as String? ?? 'category',
      categoryColor: json['category_color'] as String? ?? '#0F766E',
      date: DateTime.parse(json['date'] as String),
      paymentMethod: json['payment_method'] as String? ?? 'Card',
      notes: json['notes'] as String?,
    );
  }
}

class ExpensePayload {
  const ExpensePayload({
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    required this.paymentMethod,
    this.notes,
  });

  final String title;
  final double amount;
  final String type;
  final int categoryId;
  final DateTime date;
  final String paymentMethod;
  final String? notes;

  Map<String, dynamic> toJson() {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return {
      'title': title.trim(),
      'amount': double.parse(amount.toStringAsFixed(2)),
      'type': type,
      'category_id': categoryId,
      'date': '$y-$m-$d',
      'payment_method': paymentMethod.trim(),
      'notes': (notes != null && notes!.trim().isNotEmpty) ? notes!.trim() : null,
    };
  }
}
