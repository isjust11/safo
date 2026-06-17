import 'dart:math';
import 'dart:typed_data';

import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/crypto/aes_service.dart';

class KeyHierarchy {
  KeyHierarchy(this._aesService);

  final AesService _aesService;

  Uint8List generateVaultDataKey() {
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(AppConstants.vaultDataKeyLength, (_) => random.nextInt(256)),
    );
  }

  Uint8List wrapVaultDataKey(Uint8List vaultDataKey, Uint8List recoveryKey) {
    return _aesService.encryptBytes(vaultDataKey, recoveryKey);
  }

  Uint8List unwrapVaultDataKey(Uint8List wrapped, Uint8List recoveryKey) {
    return _aesService.decryptBytes(wrapped, recoveryKey);
  }
}
