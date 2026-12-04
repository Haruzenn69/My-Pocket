import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_settings.dart';
import 'core/app_theme.dart';
import 'data/budget_repository.dart';
import 'screens/budget_list_screen.dart';

class MyPocketApp extends StatefulWidget {
  const MyPocketApp({
    super.key,
    required this.repository,
    this.initialThemeMode = ThemeMode.system,
    this.initialSystemColors = true,
  });

  final BudgetRepository repository;
  final ThemeMode initialThemeMode;

  /// Whether the theme follows the system palette (Material You), which is
  /// derived from the wallpaper on Android 12+. The user can turn it off from
  /// the UI to always use the MyPocket green palette.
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
    // 12+. On other platforms the schemes are null and the seeded green theme
    // is used instead.
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final lightAccent = _systemColors ? lightDynamic?.primary : null;
        final darkAccent = _systemColors ? darkDynamic?.primary : null;
        return MaterialApp(
          title: 'MyPocket',
          debugShowCheckedModeBanner: false,
          themeMode: _themeMode,
          theme: buildLightTheme(lightAccent),
          darkTheme: buildDarkTheme(darkAccent),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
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
