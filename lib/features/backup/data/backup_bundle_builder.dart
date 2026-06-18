import 'dart:typed_data';

import 'package:safo/core/security/key_session_manager.dart';

class BackupBundleBuilder {
  BackupBundleBuilder(this._keySessionManager);

  final KeySessionManager _keySessionManager;

  Future<Uint8List> build() {
    if (!_keySessionManager.isUnlocked) {
      throw StateError('Vault must be unlocked to create backup');
    }
    return _keySessionManager.getRecoveryExportPayload();
  }
}
