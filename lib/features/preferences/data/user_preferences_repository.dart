import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserPreferencesRepository {
  UserPreferencesRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _themeModeKey = 'theme_mode';
  static const _languageCodeKey = 'language_code';

  ThemeMode getThemeMode() {
    final mode = _prefs.getString(_themeModeKey);
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    String value;
    switch (mode) {
      case ThemeMode.light:
        value = 'light';
        break;
      case ThemeMode.dark:
        value = 'dark';
        break;
      case ThemeMode.system:
        value = 'system';
        break;
    }
    await _prefs.setString(_themeModeKey, value);
  }

  Locale? getLocale() {
    final code = _prefs.getString(_languageCodeKey);
    if (code == null || code.isEmpty) {
      return null; // system default
    }
    return Locale(code);
  }

  Future<void> setLocale(Locale? locale) async {
    if (locale == null) {
      await _prefs.remove(_languageCodeKey);
    } else {
      await _prefs.setString(_languageCodeKey, locale.languageCode);
    }
  }
}
