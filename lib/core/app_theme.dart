import 'package:flutter/material.dart';

// Fallback palette when the device does not provide a Material You palette.
// When the system palette is available it is used as-is (no re-seeding), which
// is what Google apps do; re-seeding from a single wallpaper color produces a
// brighter, higher-contrast palette than the system's own.
const _seedColor = Color(0xFF2E7D32);
const _darkSeedColor = Color(0xFF66BB6A);

// `fidelity` keeps the seed hue, unlike `expressive`, which rotates the hue
// and would turn the green seed into a pink palette.
const _schemeVariant = DynamicSchemeVariant.fidelity;

/// Builds the light theme. When [dynamicScheme] is provided (the system
/// Material You palette on Android 12+), it is used unchanged so the colors
/// and contrast match other apps that follow the system palette.
ThemeData buildLightTheme([ColorScheme? dynamicScheme]) {
  return _buildTheme(dynamicScheme ?? _fallbackLightScheme());
}

/// Builds the dark theme, using the system dark palette when available.
ThemeData buildDarkTheme([ColorScheme? dynamicScheme]) {
  return _buildTheme(dynamicScheme ?? _fallbackDarkScheme());
}

ColorScheme _fallbackLightScheme() {
  return ColorScheme.fromSeed(
    seedColor: _seedColor,
    dynamicSchemeVariant: _schemeVariant,
  );
}

ColorScheme _fallbackDarkScheme() {
  return ColorScheme.fromSeed(
    seedColor: _darkSeedColor,
    brightness: Brightness.dark,
    dynamicSchemeVariant: _schemeVariant,
  );
}

/// Material 3 look: large rounded shapes, tonal surfaces and friendly,
/// high-contrast text.
ThemeData _buildTheme(ColorScheme colors) {
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  final textTheme = base.textTheme.copyWith(
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    ),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    ),
  );

  final stadium = const StadiumBorder();
  final buttonText = textTheme.labelLarge?.copyWith(fontSize: 15);

  // In the system palette `surfaceContainerLow` is almost identical to the
  // background in dark mode, so dark cards use one step brighter. Light mode
  // keeps `surfaceContainerLow`, the tone that read best against the light
  // background.
  final isDark = colors.brightness == Brightness.dark;
  final cardColor = isDark
      ? colors.surfaceContainerHigh
      : colors.surfaceContainerLow;

  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
      iconTheme: IconThemeData(color: colors.onSurface),
    ),
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: stadium,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: stadium,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: buttonText,
        side: BorderSide(color: colors.outline.withValues(alpha: 0.7)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: stadium,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        shape: const CircleBorder(),
        foregroundColor: colors.onSurfaceVariant,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      elevation: 1,
      focusElevation: 2,
      hoverElevation: 2,
      highlightElevation: 3,
      extendedTextStyle: buttonText,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.inverseSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: colors.onInverseSurface,
      ),
      actionTextColor: colors.inversePrimary,
      elevation: 2,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: colors.onSurfaceVariant.withValues(alpha: 0.4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant.withValues(alpha: 0.7),
      ),
      prefixIconColor: colors.onSurfaceVariant,
      helperStyle: textTheme.bodySmall,
      errorStyle: textTheme.bodySmall?.copyWith(color: colors.error),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.primary,
      linearTrackColor: colors.surfaceContainerHighest,
      linearMinHeight: 10,
      borderRadius: BorderRadius.circular(100),
    ),
    dividerTheme: DividerThemeData(
      color: colors.outlineVariant.withValues(alpha: 0.5),
      space: 1,
      thickness: 1,
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      iconColor: colors.onSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    chipTheme: ChipThemeData(
      shape: stadium,
      side: BorderSide.none,
      backgroundColor: colors.surfaceContainerHigh,
      selectedColor: colors.secondaryContainer,
      labelStyle: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      textStyle: textTheme.bodyLarge,
    ),
    dividerColor: colors.outlineVariant,
  );
}
