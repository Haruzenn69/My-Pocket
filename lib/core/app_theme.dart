import 'package:material_ui/material_ui.dart';

// The app's own "kawaii" palette: a warm cream canvas with pastel accents.
// It is the default look; the system (Material You) palette is opt-in from the
// appearance sheet (the palette button on the dashboard).
//
// Pastel hues used by the decorative background shapes.
const kawaiiPink = Color(0xFFF6B6CD);
const kawaiiPeach = Color(0xFFFFCFA8);
const kawaiiLavender = Color(0xFFCDBDF2);
const kawaiiMint = Color(0xFFA9E5C8);
const kawaiiButter = Color(0xFFFFE8A3);
const kawaiiSky = Color(0xFFB7DCF7);

// Warm whites keep the cream canvas from making pure white surfaces look
// slightly blue, while the darker field fills keep inputs from washing out.
// The light field is an off-white so it stays visible on both the warm card
// and the pure white dialogs/sheets.
const _kawaiiCardLight = Color(0xFFFFFBF4);
const _kawaiiFieldLight = Color(0xFFF6EFE7);
const _kawaiiFieldDark = Color(0xFF4A3B31);

/// Builds the light theme. When [dynamicScheme] is provided (the system
/// Material You palette on Android 12+), it is used unchanged so the colors
/// and contrast match other apps that follow the system palette.
ThemeData buildLightTheme([ColorScheme? dynamicScheme]) {
  return _buildTheme(
    dynamicScheme ?? _kawaiiLightScheme(),
    isKawaii: dynamicScheme == null,
  );
}

/// Builds the dark theme, using the system dark palette when available.
ThemeData buildDarkTheme([ColorScheme? dynamicScheme]) {
  return _buildTheme(
    dynamicScheme ?? _kawaiiDarkScheme(),
    isKawaii: dynamicScheme == null,
  );
}

/// Cream background, rose primary and pastel containers.
ColorScheme _kawaiiLightScheme() {
  return ColorScheme.fromSeed(
    seedColor: const Color(0xFFE58AAD),
    brightness: Brightness.light,
  ).copyWith(
    primary: const Color(0xFFBE5C86),
    onPrimary: const Color(0xFFFFFFFF),
    primaryContainer: const Color(0xFFFFD3E3),
    onPrimaryContainer: const Color(0xFF541F35),
    secondary: const Color(0xFF8B79C7),
    onSecondary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFE7DEFF),
    onSecondaryContainer: const Color(0xFF35265C),
    tertiary: const Color(0xFF3F9B7C),
    onTertiary: const Color(0xFFFFFFFF),
    tertiaryContainer: const Color(0xFFC5F2DE),
    onTertiaryContainer: const Color(0xFF113A2C),
    error: const Color(0xFFBD403B),
    onError: const Color(0xFFFFFFFF),
    errorContainer: const Color(0xFFFFDAD7),
    onErrorContainer: const Color(0xFF410002),
    surface: const Color(0xFFFFF8EE),
    onSurface: const Color(0xFF4A3A33),
    onSurfaceVariant: const Color(0xFF806B60),
    surfaceContainerLowest: const Color(0xFFFFFFFF),
    surfaceContainerLow: const Color(0xFFFFFCF6),
    surfaceContainer: const Color(0xFFFCF1E3),
    surfaceContainerHigh: const Color(0xFFF7E8D6),
    surfaceContainerHighest: const Color(0xFFF1DDC8),
    outline: const Color(0xFFC9B4A3),
    outlineVariant: const Color(0xFFECDCCB),
    inverseSurface: const Color(0xFF3A2E29),
    onInverseSurface: const Color(0xFFFBEADF),
    inversePrimary: const Color(0xFFF3AFC8),
    surfaceTint: const Color(0xFFBE5C86),
    shadow: const Color(0xFF000000),
    scrim: const Color(0xFF000000),
    surfaceDim: const Color(0xFFEEDFCC),
    surfaceBright: const Color(0xFFFFF8EE),
  );
}

/// Warm cocoa background with pastel pink, lavender and mint accents.
ColorScheme _kawaiiDarkScheme() {
  return ColorScheme.fromSeed(
    seedColor: const Color(0xFFE58AAD),
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xFFF3AFC8),
    onPrimary: const Color(0xFF4E2033),
    primaryContainer: const Color(0xFF6E3950),
    onPrimaryContainer: const Color(0xFFFFD8E5),
    secondary: const Color(0xFFC9BBF4),
    onSecondary: const Color(0xFF322457),
    secondaryContainer: const Color(0xFF483A6D),
    onSecondaryContainer: const Color(0xFFE8DFFF),
    tertiary: const Color(0xFF9FE2C5),
    onTertiary: const Color(0xFF0B3A2B),
    tertiaryContainer: const Color(0xFF295444),
    onTertiaryContainer: const Color(0xFFC0F3DE),
    error: const Color(0xFFFFB4AB),
    onError: const Color(0xFF690005),
    errorContainer: const Color(0xFF93000A),
    onErrorContainer: const Color(0xFFFFDAD6),
    surface: const Color(0xFF1F1713),
    onSurface: const Color(0xFFF6E8DC),
    onSurfaceVariant: const Color(0xFFD5C0B0),
    surfaceContainerLowest: const Color(0xFF16100D),
    surfaceContainerLow: const Color(0xFF261D18),
    surfaceContainer: const Color(0xFF2C221C),
    surfaceContainerHigh: const Color(0xFF372B23),
    surfaceContainerHighest: const Color(0xFF42342B),
    outline: const Color(0xFF9E8776),
    outlineVariant: const Color(0xFF4F3F35),
    inverseSurface: const Color(0xFFF6E8DC),
    onInverseSurface: const Color(0xFF382F2A),
    inversePrimary: const Color(0xFFBE5C86),
    surfaceTint: const Color(0xFFF3AFC8),
    shadow: const Color(0xFF000000),
    scrim: const Color(0xFF000000),
    surfaceDim: const Color(0xFF1F1713),
    surfaceBright: const Color(0xFF4A3B31),
  );
}

/// Material 3 look: large rounded shapes, tonal surfaces and friendly,
/// high-contrast text.
ThemeData _buildTheme(ColorScheme colors, {required bool isKawaii}) {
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

  // Cards use a warm white on the cream canvas (and one step brighter than the
  // cocoa background in dark mode) so they always stand out from the backdrop.
  final isDark = colors.brightness == Brightness.dark;
  final cardColor = isDark
      ? colors.surfaceContainerHigh
      : isKawaii
      ? _kawaiiCardLight
      : colors.surfaceContainerLowest;

  // Inputs are pure white in the cream light theme, darker than the containers
  // in the cocoa dark theme, and a solid (not translucent) tone when following
  // a wallpaper palette so the fill stays visible.
  final fieldFillColor = isDark
      ? isKawaii
            ? _kawaiiFieldDark
            : colors.surfaceContainerHighest
      : isKawaii
      ? _kawaiiFieldLight
      : colors.surfaceContainerHighest;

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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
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
      backgroundColor: isDark
          ? colors.surfaceContainerHigh
          : isKawaii
          ? _kawaiiCardLight
          : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? colors.surfaceContainerLow : Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: colors.onSurfaceVariant.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFillColor,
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
      color: isDark ? colors.surfaceContainerHigh : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      textStyle: textTheme.bodyLarge,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: isDark ? colors.surfaceContainerHigh : Colors.white,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: isDark
          ? colors.surfaceContainerHigh
          : Colors.white,
      headerForegroundColor: colors.onSurface,
    ),
    dividerColor: colors.outlineVariant,
  );
}
