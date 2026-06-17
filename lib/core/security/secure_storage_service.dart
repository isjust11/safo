import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  SecureStorageService()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        );

  static const _pinHashKey = 'pin_hash';
  static const _recoverySaltKey = 'recovery_salt';
  static const _wrappedVdkRecoveryKey = 'wrapped_vdk_recovery';
  static const _vaultInitializedKey = 'vault_initialized';
  static const _biometricEnabledKey = 'biometric_enabled';
  static const _pinAttemptsKey = 'pin_attempts';
  static const _pinLockoutUntilKey = 'pin_lockout_until';

  final FlutterSecureStorage _storage;

  Future<void> saveVaultCredentials({
    required String pinHash,
    required Uint8List recoverySalt,
    required Uint8List wrappedVdkRecovery,
  }) async {
    await _storage.write(key: _pinHashKey, value: pinHash);
    await _storage.write(key: _recoverySaltKey, value: base64Encode(recoverySalt));
    await _storage.write(
      key: _wrappedVdkRecoveryKey,
      value: base64Encode(wrappedVdkRecovery),
    );
    await _storage.write(key: _vaultInitializedKey, value: 'true');
  }

  Future<String?> getPinHash() => _storage.read(key: _pinHashKey);

  Future<Uint8List?> getRecoverySalt() async {
    final value = await _storage.read(key: _recoverySaltKey);
    if (value == null) return null;
    return base64Decode(value);
  }

  Future<Uint8List?> getWrappedVdk() async {
    final value = await _storage.read(key: _wrappedVdkRecoveryKey);
    if (value == null) return null;
    return base64Decode(value);
  }

  Future<bool> isVaultInitialized() async {
    final value = await _storage.read(key: _vaultInitializedKey);
    return value == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(
      key: _biometricEnabledKey,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);
    return value == 'true';
  }

  Future<int> getPinAttempts() async {
    final value = await _storage.read(key: _pinAttemptsKey);
    return int.tryParse(value ?? '') ?? 0;
  }

  Future<void> setPinAttempts(int attempts) async {
    await _storage.write(key: _pinAttemptsKey, value: attempts.toString());
  }

  Future<DateTime?> getPinLockoutUntil() async {
    final value = await _storage.read(key: _pinLockoutUntilKey);
    if (value == null) return null;
    final millis = int.tryParse(value);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> setPinLockoutUntil(DateTime? until) async {
    if (until == null) {
      await _storage.delete(key: _pinLockoutUntilKey);
      return;
    }
    await _storage.write(
      key: _pinLockoutUntilKey,
      value: until.millisecondsSinceEpoch.toString(),
    );
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
