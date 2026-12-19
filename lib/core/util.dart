import 'dart:math';

import 'package:flutter/material.dart';

import 'tr.dart';

/// Icons keyed by the same names as the web version.
const Map<String, IconData> kIcons = {
  'wallet': Icons.account_balance_wallet_rounded,
  'briefcase': Icons.work_rounded,
  'laptop': Icons.laptop_rounded,
  'home': Icons.home_rounded,
  'coffee': Icons.coffee_rounded,
  'car': Icons.directions_car_rounded,
  'bag': Icons.shopping_bag_rounded,
  'heart': Icons.favorite_rounded,
  'zap': Icons.bolt_rounded,
  'star': Icons.star_rounded,
  'book': Icons.menu_book_rounded,
  'target': Icons.track_changes_rounded,
  'piggy': Icons.savings_rounded,
  'plane': Icons.flight_rounded,
  'mosque': Icons.mosque_rounded,
  'phone': Icons.smartphone_rounded,
  'gift': Icons.card_giftcard_rounded,
  'school': Icons.school_rounded,
  'ring': Icons.diamond_rounded,
  'shield': Icons.health_and_safety_rounded,
  'store': Icons.storefront_rounded,
  'game': Icons.sports_esports_rounded,
};
IconData iconOf(String? k) => kIcons[k] ?? Icons.category_rounded;

const kGoalIcons = ['target', 'piggy', 'car', 'home', 'plane', 'mosque', 'phone', 'laptop', 'school', 'ring', 'gift', 'shield', 'store', 'game', 'heart', 'star'];
const kCatIcons = ['wallet', 'briefcase', 'laptop', 'home', 'coffee', 'car', 'bag', 'heart', 'zap', 'star', 'book', 'phone', 'gift', 'store', 'game', 'plane'];
const kColors = ['#6366F1', '#8B5CF6', '#F43F5E', '#F59E0B', '#3B82F6', '#10B981', '#EF4444', '#EC4899', '#06B6D4', '#84CC16', '#FF7849', '#9333EA'];

Color hexColor(String? h) {
  final s = (h ?? '#6366F1').replaceAll('#', '');
  return Color(int.tryParse('FF${s.padLeft(6, '0').substring(0, 6)}', radix: 16) ?? 0xFF6366F1);
}

final _rnd = Random.secure();
String newId() {
  String h(int n) => List.generate(n, (_) => _rnd.nextInt(16).toRadixString(16)).join();
  return '${h(8)}-${h(4)}-4${h(3)}-${'89ab'[_rnd.nextInt(4)]}${h(3)}-${h(12)}';
}

String pad2(int n) => n.toString().padLeft(2, '0');
String dayKey(DateTime d) => '${d.year}-${pad2(d.month)}-${pad2(d.day)}';
String monthKey(DateTime d) => '${d.year}-${pad2(d.month)}';
DateTime parseDay(String s) {
  final p = s.split('-').map((e) => int.tryParse(e) ?? 1).toList();
  return DateTime(p[0], p.length > 1 ? p[1] : 1, p.length > 2 ? p[2] : 1);
}

String addMonths(String key, int n) {
  final d = parseDay('$key-01');
  return monthKey(DateTime(d.year, d.month + n, 1));
}

String fmtDate(String s) {
  final d = parseDay(s);
  return '${pad2(d.day)}/${pad2(d.month)}/${d.year}';
}

String monthLabel(String key, String lang) {
  final d = parseDay('$key-01');
  return '${kMonths[lang]![d.month - 1]} ${d.year}';
}

/// "35 000 DA" with non-breaking spaces, wrapped in an LTR isolate for Arabic text.
String fmtDA(num n, {bool hide = false}) {
  if (hide) return '\u2066••••\u00A0DA\u2069';
  final v = n.abs().round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '\u00A0');
  return '\u2066${n < 0 ? '-' : ''}$v\u00A0DA\u2069';
}

/// Parses "35 000", "35.000,50", "35000.5" …
double? parseAmount(String raw) {
  var s = raw.trim().replaceAll(RegExp(r'[\s\u00A0]'), '');
  if (s.isEmpty) return null;
  s = (s.contains(',') && s.contains('.')) ? s.replaceAll('.', '').replaceAll(',', '.') : s.replaceAll(',', '.');
  final v = double.tryParse(s);
  return (v == null || !v.isFinite) ? null : v;
}
