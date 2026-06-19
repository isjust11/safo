import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/core/security/biometric_key_service.dart';
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/core/security/secure_storage_service.dart';
import 'package:safo/core/subscription/feature_gate_service.dart';
import 'package:safo/features/backup/data/auto_backup_scheduler.dart';
import 'package:safo/features/settings/cubit/settings_state.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kAutoLockSeconds = 'auto_lock_seconds';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(
    this._prefs,
    this._keySession,
    this._secureStorage,
    this._biometricKeyService,
    this._subscriptionRepository,
    this._featureGate,
    this._autoBackupScheduler,
  ) : super(const SettingsState());

  final SharedPreferences _prefs;
  final KeySessionManager _keySession;
  final SecureStorageService _secureStorage;
  final BiometricKeyService _biometricKeyService;
  final SubscriptionRepository _subscriptionRepository;
  final FeatureGateService _featureGate;
  final AutoBackupScheduler _autoBackupScheduler;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final seconds = _prefs.getInt(_kAutoLockSeconds) ?? 60;
    final biometric = await _secureStorage.isBiometricEnabled();
    final bioAvailable = await _biometricKeyService.isAvailable();
    final isPremium = await _subscriptionRepository.isPremium();
    emit(state.copyWith(
      autoLockSeconds: seconds,
      biometricEnabled: biometric,
      biometricAvailable: bioAvailable,
      autoBackupEnabled: _autoBackupScheduler.isEnabled,
      isPremium: isPremium,
      isLoading: false,
    ));
    _keySession.setAutoLockSeconds(seconds);
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    await _prefs.setInt(_kAutoLockSeconds, seconds);
    _keySession.setAutoLockSeconds(seconds);
    emit(state.copyWith(autoLockSeconds: seconds));
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      if (!state.biometricAvailable) return;
      try {
        final vdk = _keySession.vaultDataKey;
        await _biometricKeyService.wrapVaultDataKeyWithBiometric(vdk);
        emit(state.copyWith(biometricEnabled: true));
      } catch (_) {
        emit(state.copyWith(biometricEnabled: false));
      }
    } else {
      await _biometricKeyService.deleteBiometricWrap();
      emit(state.copyWith(biometricEnabled: false));
    }
  }

  Future<bool> setAutoBackupEnabled(bool enabled) async {
    if (enabled && !await _featureGate.canAutoBackup()) {
      return false;
    }
    await _autoBackupScheduler.setEnabled(enabled);
    emit(state.copyWith(autoBackupEnabled: enabled));
    return true;
  }

  void refreshPremiumStatus(bool isPremium) {
    emit(state.copyWith(isPremium: isPremium));
  }
}
