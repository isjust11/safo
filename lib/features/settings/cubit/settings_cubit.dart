import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/core/security/secure_storage_service.dart';
import 'package:safo/features/settings/cubit/settings_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kAutoLockSeconds = 'auto_lock_seconds';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(
    this._prefs,
    this._keySession,
    this._secureStorage,
  ) : super(const SettingsState());

  final SharedPreferences _prefs;
  final KeySessionManager _keySession;
  final SecureStorageService _secureStorage;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final seconds = _prefs.getInt(_kAutoLockSeconds) ?? 60;
    final biometric = await _secureStorage.isBiometricEnabled();
    emit(state.copyWith(
      autoLockSeconds: seconds,
      biometricEnabled: biometric,
      isLoading: false,
    ));
    _keySession.setAutoLockSeconds(seconds);
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    await _prefs.setInt(_kAutoLockSeconds, seconds);
    _keySession.setAutoLockSeconds(seconds);
    emit(state.copyWith(autoLockSeconds: seconds));
  }
}
