import 'package:flutter/material.dart';

/// Light palette: white, black text, grey cards and a green accent.
class MKCColors {
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF4F5F7);
  static const Color surfaceHigh = Color(0xFFE9EBEF);
  static const Color text = Color(0xFF0B0B0B);
  static const Color accent = Color(0xFF1A9E5C);
  static const Color muted = Color(0xFF6B7280);
  static const Color live = Color(0xFFE5484D);
  static const Color warning = Color(0xFFF5A524);
}

ThemeData mkcTheme() {
  final base = ThemeData(brightness: Brightness.light, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: MKCColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MKCColors.accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: MKCColors.text,
      onPrimary: Colors.white,
      surface: MKCColors.background,
      onSurface: MKCColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: MKCColors.background,
      foregroundColor: MKCColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MKCColors.text,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: MKCColors.background,
      indicatorColor: Colors.transparent,
    ),
  );
}
