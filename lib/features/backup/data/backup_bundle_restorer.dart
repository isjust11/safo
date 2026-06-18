import 'dart:typed_data';

import 'package:safo/core/security/biometric_key_service.dart';
import 'package:safo/core/security/key_session_manager.dart';

class BackupBundleRestorer {
  BackupBundleRestorer(
    this._keySessionManager,
    this._biometricKeyService,
  );

  final KeySessionManager _keySessionManager;
  final BiometricKeyService _biometricKeyService;

  Future<void> restore(Uint8List backupEnc, String pin) async {
    await _keySessionManager.importRecoveryBackup(backupEnc, pin);
    await _biometricKeyService.deleteBiometricWrap();
  }
}
