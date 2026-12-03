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
  });

  final BudgetRepository repository;
  final ThemeMode initialThemeMode;

  @override
  State<MyPocketApp> createState() => _MyPocketAppState();
}

class _MyPocketAppState extends State<MyPocketApp> {
  late ThemeMode _themeMode = widget.initialThemeMode;

  void _changeThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    AppSettings.saveThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyPocket',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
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
      ),
    );
  }
}
