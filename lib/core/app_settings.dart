import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small persisted settings store.
class AppSettings {
  AppSettings._();

  static const _themeModeKey = 'theme_mode';
  static const _systemColorsKey = 'system_colors_enabled';

  static Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    switch (prefs.getString(_themeModeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }

  /// Returns whether the app should follow the system color palette.
  ///
  /// `null` means the preference was never saved; the app then follows the
  /// system palette, falling back to its green seed where unavailable.
  static Future<bool?> loadSystemColorsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_systemColorsKey);
  }

  static Future<void> saveSystemColorsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_systemColorsKey, enabled);
  }
}
