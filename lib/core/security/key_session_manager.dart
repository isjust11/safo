import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/crypto/key_hierarchy.dart';
import 'package:safo/core/crypto/pbkdf2_service.dart';
import 'package:safo/core/security/auth_state.dart';
import 'package:safo/core/security/biometric_key_service.dart';
import 'package:safo/core/security/field_encryption_service.dart';
import 'package:safo/core/security/file_encryption_service.dart';
import 'package:safo/core/security/recovery_export_service.dart';
import 'package:safo/core/security/secure_storage_service.dart';
import 'package:safo/data/local/isar_service.dart';

class KeySessionManager with WidgetsBindingObserver {
  KeySessionManager({
    required SecureStorageService secureStorage,
    required Pbkdf2Service pbkdf2Service,
    required KeyHierarchy keyHierarchy,
    required BiometricKeyService biometricKeyService,
    required IsarService isarService,
    required FileEncryptionService fileEncryptionService,
    required FieldEncryptionService fieldEncryptionService,
    required RecoveryExportService recoveryExportService,
  })  : _secureStorage = secureStorage,
        _pbkdf2Service = pbkdf2Service,
        _keyHierarchy = keyHierarchy,
        _biometricKeyService = biometricKeyService,
        _isarService = isarService,
        _fileEncryptionService = fileEncryptionService,
        _fieldEncryptionService = fieldEncryptionService,
        _recoveryExportService = recoveryExportService;

  final SecureStorageService _secureStorage;
  final Pbkdf2Service _pbkdf2Service;
  final KeyHierarchy _keyHierarchy;
  final BiometricKeyService _biometricKeyService;
  final IsarService _isarService;
  final FileEncryptionService _fileEncryptionService;
  final FieldEncryptionService _fieldEncryptionService;
  final RecoveryExportService _recoveryExportService;

  AuthState _authState = AuthState.setupRequired;
  Uint8List? _vaultDataKey;
  Uint8List? _recoveryKey;
  Timer? _autoLockTimer;
  int _autoLockSeconds = AppConstants.defaultAutoLockSeconds;
  bool _observerRegistered = false;

  AuthState get authState => _authState;

  bool get isUnlocked => _authState == AuthState.unlocked;

  Uint8List get vaultDataKey {
    final key = _vaultDataKey;
    if (key == null) {
      throw StateError('Vault is locked');
    }
    return key;
  }

  Uint8List? get recoveryKey => _recoveryKey;

  Future<AuthState> resolveInitialState() async {
    final initialized = await _secureStorage.isVaultInitialized();
    _authState = initialized ? AuthState.locked : AuthState.setupRequired;
    return _authState;
  }

  Future<void> setupVault(
    String pin, {
    bool enableBiometric = false,
  }) async {
    final recoverySalt = _pbkdf2Service.generateRecoverySalt();
    final recoveryKey = _pbkdf2Service.deriveRecoveryKey(pin, recoverySalt);
    final vaultDataKey = _keyHierarchy.generateVaultDataKey();
    final wrappedVdk = _keyHierarchy.wrapVaultDataKey(vaultDataKey, recoveryKey);
    final pinHash = _pbkdf2Service.hashPin(pin, recoverySalt);

    await _secureStorage.saveVaultCredentials(
      pinHash: pinHash,
      recoverySalt: recoverySalt,
      wrappedVdkRecovery: wrappedVdk,
    );

    if (enableBiometric && await _biometricKeyService.isAvailable()) {
      await _biometricKeyService.wrapVaultDataKeyWithBiometric(vaultDataKey);
    }

    await _openSession(vaultDataKey, recoveryKey);
    _authState = AuthState.unlocked;
    _registerLifecycleObserver();
  }

  Future<bool> unlockWithPin(String pin) async {
    final lockoutUntil = await _secureStorage.getPinLockoutUntil();
    if (lockoutUntil != null && DateTime.now().isBefore(lockoutUntil)) {
      throw PinLockoutException(lockoutUntil);
    }

    final recoverySalt = await _secureStorage.getRecoverySalt();
    final pinHash = await _secureStorage.getPinHash();
    final wrappedVdk = await _secureStorage.getWrappedVdk();

    if (recoverySalt == null || pinHash == null || wrappedVdk == null) {
      throw const VaultNotInitializedException();
    }

    if (!_pbkdf2Service.verifyPin(pin, pinHash, recoverySalt)) {
      await _recordFailedPinAttempt();
      return false;
    }

    await _secureStorage.setPinAttempts(0);
    await _secureStorage.setPinLockoutUntil(null);

    final recoveryKey = _pbkdf2Service.deriveRecoveryKey(pin, recoverySalt);
    final vaultDataKey = _keyHierarchy.unwrapVaultDataKey(wrappedVdk, recoveryKey);
    await _openSession(vaultDataKey, recoveryKey);
    _authState = AuthState.unlocked;
    _registerLifecycleObserver();
    return true;
  }

  Future<bool> unlockWithBiometric() async {
    if (!await _secureStorage.isBiometricEnabled()) {
      return false;
    }

    final vaultDataKey = await _biometricKeyService.unwrapVaultDataKeyWithBiometric();
    if (vaultDataKey == null) {
      return false;
    }

    await _openSession(vaultDataKey, null);
    _authState = AuthState.unlocked;
    _registerLifecycleObserver();
    return true;
  }

  Future<void> changePin(String oldPin, String newPin) async {
    final unlocked = await unlockWithPin(oldPin);
    if (!unlocked) {
      throw const InvalidPinException();
    }

    final recoverySalt = await _secureStorage.getRecoverySalt();
    final wrappedVdk = await _secureStorage.getWrappedVdk();
    if (recoverySalt == null || wrappedVdk == null) {
      throw const VaultNotInitializedException();
    }

    final vdk = vaultDataKey;
    final newRecoveryKey = _pbkdf2Service.deriveRecoveryKey(newPin, recoverySalt);
    final newWrappedVdk = _keyHierarchy.wrapVaultDataKey(vdk, newRecoveryKey);
    final newPinHash = _pbkdf2Service.hashPin(newPin, recoverySalt);

    await _secureStorage.saveVaultCredentials(
      pinHash: newPinHash,
      recoverySalt: recoverySalt,
      wrappedVdkRecovery: newWrappedVdk,
    );

    _recoveryKey = newRecoveryKey;

    if (await _secureStorage.isBiometricEnabled()) {
      await _biometricKeyService.deleteBiometricWrap();
      await _biometricKeyService.wrapVaultDataKeyWithBiometric(vdk);
    }
  }

  Future<Uint8List> getRecoveryExportPayload() {
    final vdk = vaultDataKey;
    final recoveryKey = _recoveryKey;
    if (recoveryKey == null) {
      throw StateError('Recovery export requires PIN unlock');
    }
    return _recoveryExportService.buildBackupEncWithSaltPrefix(
      vaultDataKey: vdk,
      recoveryKey: recoveryKey,
      secureStorage: _secureStorage,
      isarService: _isarService,
      fileEncryptionService: _fileEncryptionService,
    );
  }

  Future<void> clearBiometricAfterRestore() =>
      _biometricKeyService.deleteBiometricWrap();

  Future<void> importRecoveryBackup(Uint8List backupEnc, String pin) {
    return _recoveryExportService.restoreFromBackupEnc(
      backupEnc: backupEnc,
      pin: pin,
      secureStorage: _secureStorage,
      pbkdf2Service: _pbkdf2Service,
      keyHierarchy: _keyHierarchy,
      isarService: _isarService,
      fileEncryptionService: _fileEncryptionService,
      onUnlocked: (vdk, recoveryKey) async {
        await _openSession(vdk, recoveryKey);
        _authState = AuthState.unlocked;
        _registerLifecycleObserver();
      },
    );
  }

  void setAutoLockSeconds(int seconds) {
    _autoLockSeconds = seconds.clamp(30, 300);
  }

  Future<void> wipeVaultData() async {
    lock();
    await _secureStorage.clearAll();
    try {
      final dir = await getApplicationDocumentsDirectory();
      for (final sub in [AppConstants.vaultFilesDir, AppConstants.vaultThumbsDir]) {
        final folder = Directory('${dir.path}/$sub');
        if (await folder.exists()) await folder.delete(recursive: true);
      }
    } catch (_) {
      // Best-effort — if deletion fails the keys are already gone
    }
    _authState = AuthState.setupRequired;
  }

  void lock() {
    _cancelAutoLockTimer();
    _zeroizeKey(_vaultDataKey);
    _zeroizeKey(_recoveryKey);
    _vaultDataKey = null;
    _recoveryKey = null;
    _fileEncryptionService.setSessionKey(null);
    _fieldEncryptionService.setSessionKey(null);
    _isarService.close();
    _authState = AuthState.locked;
  }

  void onAppLifecycleChanged(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _scheduleAutoLock();
    } else if (state == AppLifecycleState.resumed) {
      _cancelAutoLockTimer();
    }
  }

  void dispose() {
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    _cancelAutoLockTimer();
    lock();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onAppLifecycleChanged(state);
  }

  Future<void> _openSession(Uint8List vaultDataKey, Uint8List? recoveryKey) async {
    _vaultDataKey = Uint8List.fromList(vaultDataKey);
    _recoveryKey = recoveryKey != null ? Uint8List.fromList(recoveryKey) : null;
    _fileEncryptionService.setSessionKey(_vaultDataKey);
    _fieldEncryptionService.setSessionKey(_vaultDataKey);
    await _isarService.open(_vaultDataKey!);
  }

  Future<void> _recordFailedPinAttempt() async {
    final attempts = await _secureStorage.getPinAttempts() + 1;
    await _secureStorage.setPinAttempts(attempts);
    if (attempts >= AppConstants.maxPinAttempts) {
      await _secureStorage.setPinLockoutUntil(
        DateTime.now().add(const Duration(seconds: AppConstants.pinLockoutSeconds)),
      );
      await _secureStorage.setPinAttempts(0);
    }
  }

  void _registerLifecycleObserver() {
    if (_observerRegistered) return;
    WidgetsBinding.instance.addObserver(this);
    _observerRegistered = true;
  }

  void _scheduleAutoLock() {
    _cancelAutoLockTimer();
    if (_authState != AuthState.unlocked) return;
    _autoLockTimer = Timer(Duration(seconds: _autoLockSeconds), lock);
  }

  void _cancelAutoLockTimer() {
    _autoLockTimer?.cancel();
    _autoLockTimer = null;
  }

  void _zeroizeKey(Uint8List? key) {
    if (key == null) return;
    for (var i = 0; i < key.length; i++) {
      key[i] = 0;
    }
  }
}

class PinLockoutException implements Exception {
  PinLockoutException(this.until);

  final DateTime until;
}

class VaultNotInitializedException implements Exception {
  const VaultNotInitializedException();
}

class InvalidPinException implements Exception {
  const InvalidPinException();
}
