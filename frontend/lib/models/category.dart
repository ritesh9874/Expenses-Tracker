class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
  });

  final int id;
  final String name;
  final String type; // 'expense' | 'income'
  final String icon;
  final String color;

  bool get isIncome => type == 'income';

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      type: json['type'] as String,
      icon: json['icon'] as String? ?? 'category',
      color: json['color'] as String? ?? '#0F766E',
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'name': name,
        'type': type,
        'icon': icon,
        'color': color,
      };
}
