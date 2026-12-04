import 'package:flutter/material.dart';

/// Gives every category a stable color + icon so lists, charts and legends
/// all agree. Colors are derived from the name, so custom categories get a
/// consistent look without any stored data.
class CategoryStyle {
  CategoryStyle._();

  static const List<Color> palette = [
    Color(0xFF0F766E), // teal
    Color(0xFF6366F1), // indigo
    Color(0xFFF59E0B), // amber
    Color(0xFFEC4899), // pink
    Color(0xFF3B82F6), // blue
    Color(0xFF8B5CF6), // violet
    Color(0xFFEF4444), // red
    Color(0xFF10B981), // emerald
    Color(0xFFF97316), // orange
    Color(0xFF06B6D4), // cyan
  ];

  static const Map<String, Color> _known = {
    'food': Color(0xFFF97316),
    'bills': Color(0xFF3B82F6),
    'shopping': Color(0xFFEC4899),
    'entertainment': Color(0xFF8B5CF6),
    'transport': Color(0xFF10B981),
  };

  static Color colorFor(String name) {
    final key = name.trim().toLowerCase();
    final known = _known[key];
    if (known != null) return known;
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return palette[hash % palette.length];
  }

  static Color colorAt(int index) => palette[index % palette.length];

  static IconData iconFor(String name) {
    final key = name.trim().toLowerCase();
    if (key.contains('food') ||
        key.contains('grocer') ||
        key.contains('dining') ||
        key.contains('restaurant')) {
      return Icons.restaurant_rounded;
    }
    if (key.contains('bill') || key.contains('rent') || key.contains('util')) {
      return Icons.receipt_long_rounded;
    }
    if (key.contains('shop')) return Icons.shopping_bag_rounded;
    if (key.contains('entertain') ||
        key.contains('movie') ||
        key.contains('game')) {
      return Icons.movie_rounded;
    }
    if (key.contains('transport') ||
        key.contains('travel') ||
        key.contains('fuel') ||
        key.contains('car')) {
      return Icons.directions_car_rounded;
    }
    if (key.contains('health') || key.contains('medic')) {
      return Icons.favorite_rounded;
    }
    if (key.contains('payback')) return Icons.sync_alt_rounded;
    return Icons.sell_rounded;
  }
}
