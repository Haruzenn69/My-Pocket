import 'package:flutter/material.dart';

const _seedColor = Color(0xFF2E7D32);
const _darkSeedColor = Color(0xFF4CAF50);

ThemeData buildLightTheme() {
  final colorScheme = ColorScheme.fromSeed(seedColor: _seedColor);
  return _buildTheme(
    colorScheme: colorScheme,
    borderAlpha: 0.5,
    cardBorderAlpha: 0.5,
  );
}

ThemeData buildDarkTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: _darkSeedColor,
    brightness: Brightness.dark,
  );
  return _buildTheme(
    colorScheme: colorScheme,
    borderAlpha: 0.5,
    cardBorderAlpha: 0.3,
  );
}

ThemeData _buildTheme({
  required ColorScheme colorScheme,
  required double borderAlpha,
  required double cardBorderAlpha,
}) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
    cardTheme: CardThemeData(
      color: colorScheme.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: cardBorderAlpha),
          width: 1,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colorScheme.outline.withValues(alpha: borderAlpha),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
    ),
  );
}
