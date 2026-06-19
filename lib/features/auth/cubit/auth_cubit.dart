import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/core/security/auth_state.dart' as core;
import 'package:safo/core/security/biometric_key_service.dart';
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/core/security/secure_storage_service.dart';
import 'package:safo/features/auth/cubit/auth_state.dart';

class AuthCubit extends Cubit<AuthUiState> {
  AuthCubit(
    this._keySessionManager,
    this._biometricKeyService,
    this._secureStorage,
  ) : super(const AuthUiState());

  final KeySessionManager _keySessionManager;
  final BiometricKeyService _biometricKeyService;
  final SecureStorageService _secureStorage;

  Future<void> initialize() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final authState = await _keySessionManager.resolveInitialState();
    final biometricAvailable = await _biometricKeyService.isAvailable();
    final biometricEnabled = await _secureStorage.isBiometricEnabled();
    final lockoutUntil = await _secureStorage.getPinLockoutUntil();

    emit(
      state.copyWith(
        authState: authState,
        isLoading: false,
        isInitialized: true,
        biometricAvailable: biometricAvailable,
        biometricEnabled: biometricEnabled,
        lockoutUntil: lockoutUntil,
      ),
    );
  }

  Future<void> setupVault(String pin, {bool enableBiometric = false}) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _keySessionManager.setupVault(pin, enableBiometric: enableBiometric);
      emit(
        state.copyWith(
          authState: core.AuthState.unlocked,
          isLoading: false,
          biometricEnabled: enableBiometric,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: 'Setup failed'));
    }
  }

  Future<bool> unlockWithPin(String pin) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearLockout: true));
    try {
      final success = await _keySessionManager.unlockWithPin(pin);
      if (!success) {
        final lockoutUntil = await _secureStorage.getPinLockoutUntil();
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Incorrect PIN',
            lockoutUntil: lockoutUntil,
          ),
        );
        return false;
      }
      emit(
        state.copyWith(
          authState: core.AuthState.unlocked,
          isLoading: false,
        ),
      );
      return true;
    } on PinLockoutException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Too many attempts. Try again later.',
          lockoutUntil: e.until,
        ),
      );
      return false;
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorMessage: 'Unlock failed'));
      return false;
    }
  }

  Future<bool> unlockWithBiometric() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final success = await _keySessionManager.unlockWithBiometric();
    if (!success) {
      emit(state.copyWith(isLoading: false, errorMessage: 'Biometric unlock failed'));
      return false;
    }
    emit(
      state.copyWith(
        authState: core.AuthState.unlocked,
        isLoading: false,
      ),
    );
    return true;
  }

  void lock() {
    _keySessionManager.lock();
    emit(state.copyWith(authState: core.AuthState.locked, clearError: true));
  }

  Future<void> enableBiometricAfterSetup() async {
    if (!state.biometricAvailable) return;
    final vdk = _keySessionManager.vaultDataKey;
    await _biometricKeyService.wrapVaultDataKeyWithBiometric(vdk);
    emit(state.copyWith(biometricEnabled: true));
  }

  Future<void> disableBiometric() async {
    await _biometricKeyService.deleteBiometricWrap();
    emit(state.copyWith(biometricEnabled: false));
  }

  Future<void> wipeAll() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _keySessionManager.wipeVaultData();
    emit(state.copyWith(
      isLoading: false,
      authState: core.AuthState.setupRequired,
      clearError: true,
    ));
  }

  Future<void> changePin(String oldPin, String newPin) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _keySessionManager.changePin(oldPin, newPin);
      emit(state.copyWith(isLoading: false));
    } on InvalidPinException {
      emit(state.copyWith(isLoading: false, errorMessage: 'Current PIN is incorrect'));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorMessage: 'Could not change PIN'));
    }
  }
}
