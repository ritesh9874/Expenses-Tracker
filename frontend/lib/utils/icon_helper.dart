import 'package:flutter/material.dart';

class IconHelper {
  const IconHelper._();

  static const Map<String, IconData> _icons = {
    'restaurant': Icons.restaurant_rounded,
    'shopping_basket': Icons.shopping_basket_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'movie': Icons.movie_rounded,
    'medical_services': Icons.medical_services_rounded,
    'school': Icons.school_rounded,
    'flight': Icons.flight_rounded,
    'home': Icons.home_rounded,
    'payments': Icons.payments_rounded,
    'laptop_mac': Icons.laptop_mac_rounded,
    'trending_up': Icons.trending_up_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'pets': Icons.pets_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'category': Icons.category_rounded,
  };

  static List<String> get availableIcons => _icons.keys.toList();

  static const List<String> presetColors = [
    '#0F766E',
    '#059669',
    '#2563EB',
    '#7C3AED',
    '#DB2777',
    '#EA580C',
    '#DC2626',
    '#D97706',
    '#0891B2',
    '#4F46E5',
  ];

  static IconData fromKey(String key) => _icons[key] ?? Icons.category_rounded;

  static Color parseColor(String hex, {Color fallback = const Color(0xFF0F766E)}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed);
  }
}
