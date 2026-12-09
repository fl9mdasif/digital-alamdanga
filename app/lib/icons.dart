import 'package:flutter/material.dart';

/// Maps the icon name strings stored per-category in the DB to IconData.
/// Falls back to a neutral icon when unknown.
const _map = <String, IconData>{
  'account_balance': Icons.account_balance,
  'location_city': Icons.location_city,
  'local_police': Icons.local_police,
  'local_fire_department': Icons.local_fire_department,
  'school': Icons.school,
  'menu_book': Icons.menu_book,
  'local_hospital': Icons.local_hospital,
  'medical_services': Icons.medical_services,
  'family_restroom': Icons.family_restroom,
  'markunread_mailbox': Icons.markunread_mailbox,
  'terrain': Icons.terrain,
  'how_to_reg': Icons.how_to_reg,
  'agriculture': Icons.agriculture,
  'pets': Icons.pets,
  'set_meal': Icons.set_meal,
  'child_care': Icons.child_care,
  'gavel': Icons.gavel,
  'balance': Icons.balance,
  'volunteer_activism': Icons.volunteer_activism,
  'groups': Icons.groups,
  'ballot': Icons.ballot,
  'bolt': Icons.bolt,
  'engineering': Icons.engineering,
  'construction': Icons.construction,
  'food_bank': Icons.food_bank,
  'cottage': Icons.cottage,
  'insights': Icons.insights,
  'train': Icons.train,
  'apartment': Icons.apartment,
  'account_balance_wallet': Icons.account_balance_wallet,
  'storefront': Icons.storefront,
  'fitness_center': Icons.fitness_center,
  'emergency': Icons.emergency,
};

IconData iconFor(String? name) => _map[name] ?? Icons.category_outlined;

/// Parse a '#RRGGBB' hex string to a Color; fallback to primary green.
Color colorFromHex(String? hex, {Color fallback = const Color(0xFF1B7A43)}) {
  if (hex == null || !hex.startsWith('#') || hex.length != 7) return fallback;
  final v = int.tryParse(hex.substring(1), radix: 16);
  if (v == null) return fallback;
  return Color(0xFF000000 | v);
}
