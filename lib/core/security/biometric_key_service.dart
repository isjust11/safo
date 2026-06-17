import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:safo/core/security/secure_storage_service.dart';

class LocalAuthAdapter {
  LocalAuthAdapter(this._localAuth);

  final LocalAuthentication _localAuth;

  Future<bool> canCheckBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({required String reason}) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}

class BiometricKeyService {
  BiometricKeyService(this._secureStorage, this._localAuth);

  static const _biometricVdkKey = 'biometric_vdk';

  final SecureStorageService _secureStorage;
  final LocalAuthAdapter _localAuth;

  final FlutterSecureStorage _biometricStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  Future<bool> isAvailable() => _localAuth.canCheckBiometrics();

  Future<void> wrapVaultDataKeyWithBiometric(Uint8List vaultDataKey) async {
    await _biometricStorage.write(
      key: _biometricVdkKey,
      value: base64Encode(vaultDataKey),
    );
    await _secureStorage.setBiometricEnabled(true);
  }

  Future<Uint8List?> unwrapVaultDataKeyWithBiometric() async {
    final authenticated = await _localAuth.authenticate(
      reason: 'Unlock Safe Folio vault',
    );
    if (!authenticated) return null;

    final value = await _biometricStorage.read(key: _biometricVdkKey);
    if (value == null) return null;
    return base64Decode(value);
  }

  Future<void> deleteBiometricWrap() async {
    await _biometricStorage.delete(key: _biometricVdkKey);
    await _secureStorage.setBiometricEnabled(false);
  }
}
