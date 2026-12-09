import 'package:flutter/material.dart';

/// Digital Alamdanga design tokens (see AGENT.md §6). Bangla-first, call-is-hero.
class AppColors {
  static const primary = Color(0xFF1B7A43); // civic green
  static const accent = Color(0xFFF4A825); // warm amber
  static const background = Color(0xFFF5F7F6);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1A2420);
  static const muted = Color(0xFF6B7A72);
  static const danger = Color(0xFFD64545);
}

ThemeData buildTheme() {
  const fontFamily = 'Hind Siliguri';
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.accent,
      surface: AppColors.surface,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: fontFamily,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
      fontFamily: fontFamily,
    ),
    cardTheme: const CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  );
}
