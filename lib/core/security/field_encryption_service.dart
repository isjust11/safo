import 'dart:convert';
import 'dart:typed_data';

import 'package:safo/core/crypto/aes_service.dart';

class FieldEncryptionService {
  FieldEncryptionService(this._aesService);

  final AesService _aesService;
  Uint8List? _sessionKey;

  void setSessionKey(Uint8List? key) {
    _sessionKey = key;
  }

  String encryptString(String plain) {
    final key = _requireKey();
    final encrypted = _aesService.encryptBytes(Uint8List.fromList(utf8.encode(plain)), key);
    return base64Encode(encrypted);
  }

  String decryptString(String encrypted) {
    final key = _requireKey();
    final decrypted = _aesService.decryptBytes(base64Decode(encrypted), key);
    return utf8.decode(decrypted);
  }

  Uint8List _requireKey() {
    final key = _sessionKey;
    if (key == null) {
      throw StateError('Vault is locked');
    }
    return key;
  }
}
