import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_settings.dart';
import 'core/app_theme.dart';
import 'data/budget_repository.dart';
import 'screens/budget_list_screen.dart';
import 'widgets/kawaii_background.dart';

class MyPocketApp extends StatefulWidget {
  const MyPocketApp({
    super.key,
    required this.repository,
    this.initialThemeMode = ThemeMode.system,
    this.initialSystemColors = false,
  });

  final BudgetRepository repository;
  final ThemeMode initialThemeMode;

  /// Whether the theme follows the system palette (Material You), which is
  /// derived from the wallpaper on Android 12+. Off by default so the app keeps
  /// its own cream kawaii palette; it is opt-in from the appearance sheet.
  final bool initialSystemColors;

  @override
  State<MyPocketApp> createState() => _MyPocketAppState();
}

class _MyPocketAppState extends State<MyPocketApp> {
  late ThemeMode _themeMode = widget.initialThemeMode;
  late bool _systemColors = widget.initialSystemColors;

  void _changeThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    AppSettings.saveThemeMode(mode);
  }

  void _changeSystemColors(bool enabled) {
    setState(() => _systemColors = enabled);
    AppSettings.saveSystemColorsEnabled(enabled);
  }

  @override
  Widget build(BuildContext context) {
    // DynamicColorBuilder resolves the wallpaper-derived palette on Android
    // 12+. On other platforms the schemes are null and the kawaii theme is
    // used instead.
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        // Use the full system scheme instead of re-seeding from its primary
        // color: a re-seeded palette ends up brighter and higher-contrast than
        // the palette Google apps use.
        final lightScheme =
            _systemColors && lightDynamic != null
            ? _flutterScheme(lightDynamic)
            : null;
        final darkScheme =
            _systemColors && darkDynamic != null
            ? _flutterScheme(darkDynamic)
            : null;
        return MaterialApp(
          title: 'My Pocket',
          debugShowCheckedModeBanner: false,
          themeMode: _themeMode,
          theme: buildLightTheme(lightScheme),
          darkTheme: buildDarkTheme(darkScheme),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            // Let the pastel shapes show through every screen: the MaterialApp
            // background paints the cream (or cocoa) surface, while screens and
            // app bars turn transparent so the KawaiiBackground stays visible.
            final theme = Theme.of(context);
            final seeThrough = theme.copyWith(
              scaffoldBackgroundColor: Colors.transparent,
              appBarTheme: theme.appBarTheme.copyWith(
                backgroundColor: Colors.transparent,
              ),
            );
            return Theme(
              data: seeThrough,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: theme.scaffoldBackgroundColor,
                    child: const KawaiiBackground(),
                  ),
                  child ?? const SizedBox.shrink(),
                ],
              ),
            );
          },
          home: BudgetListScreen(
            repository: widget.repository,
            themeMode: _themeMode,
            onThemeModeChanged: _changeThemeMode,
            systemColorsEnabled: _systemColors,
            onSystemColorsChanged: _changeSystemColors,
          ),
        );
      },
    );
  }
}

/// Copies the system palette (from `dynamic_color`, which builds it from the
/// OS CorePalette) into the `ColorScheme` type imported by the rest of this
/// app. The system values are used as-is so the contrast matches apps that
/// follow the system palette, like Gmail; only roles unused by the system
/// scheme are filled in from a seed.
ColorScheme _flutterScheme(mui.ColorScheme system) {
  return ColorScheme.fromSeed(
    seedColor: system.primary,
    brightness: system.brightness,
  ).copyWith(
    primary: system.primary,
    onPrimary: system.onPrimary,
    primaryContainer: system.primaryContainer,
    onPrimaryContainer: system.onPrimaryContainer,
    secondary: system.secondary,
    onSecondary: system.onSecondary,
    secondaryContainer: system.secondaryContainer,
    onSecondaryContainer: system.onSecondaryContainer,
    tertiary: system.tertiary,
    onTertiary: system.onTertiary,
    tertiaryContainer: system.tertiaryContainer,
    onTertiaryContainer: system.onTertiaryContainer,
    error: system.error,
    onError: system.onError,
    errorContainer: system.errorContainer,
    onErrorContainer: system.onErrorContainer,
    surface: system.surface,
    onSurface: system.onSurface,
    onSurfaceVariant: system.onSurfaceVariant,
    surfaceContainerLowest: system.surfaceContainerLowest,
    surfaceContainerLow: system.surfaceContainerLow,
    surfaceContainer: system.surfaceContainer,
    surfaceContainerHigh: system.surfaceContainerHigh,
    surfaceContainerHighest: system.surfaceContainerHighest,
    outline: system.outline,
    outlineVariant: system.outlineVariant,
    inverseSurface: system.inverseSurface,
    onInverseSurface: system.onInverseSurface,
    inversePrimary: system.inversePrimary,
    shadow: system.shadow,
    scrim: system.scrim,
    surfaceTint: system.surfaceTint,
  );
}
