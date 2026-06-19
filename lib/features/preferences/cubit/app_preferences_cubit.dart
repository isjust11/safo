import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/features/preferences/cubit/app_preferences_state.dart';
import 'package:safo/features/preferences/data/user_preferences_repository.dart';

class AppPreferencesCubit extends Cubit<AppPreferencesState> {
  AppPreferencesCubit(this._repository) : super(const AppPreferencesState()) {
    _loadPreferences();
  }

  final UserPreferencesRepository _repository;

  void _loadPreferences() {
    final themeMode = _repository.getThemeMode();
    final locale = _repository.getLocale();
    emit(state.copyWith(themeMode: themeMode, locale: locale));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _repository.setThemeMode(mode);
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> setLocale(Locale? locale) async {
    await _repository.setLocale(locale);
    emit(state.copyWith(locale: locale, clearLocale: locale == null));
  }
}
