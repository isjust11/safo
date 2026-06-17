import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:safo/core/constants/app_constants.dart';

class Pbkdf2Service {
  Uint8List deriveRecoveryKey(String pin, Uint8List recoverySalt) {
    final pinBytes = utf8.encode(pin);
    final derived = _pbkdf2(
      password: pinBytes,
      salt: recoverySalt,
      iterations: AppConstants.pbkdf2Iterations,
      keyLength: AppConstants.vaultDataKeyLength,
    );
    return Uint8List.fromList(derived);
  }

  String hashPin(String pin, Uint8List recoverySalt) {
    return base64Encode(deriveRecoveryKey(pin, recoverySalt));
  }

  bool verifyPin(String pin, String storedHash, Uint8List recoverySalt) {
    return _constantTimeEquals(hashPin(pin, recoverySalt), storedHash);
  }

  Uint8List generateRecoverySalt() {
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(AppConstants.recoverySaltLength, (_) => random.nextInt(256)),
    );
  }

  List<int> _pbkdf2({
    required List<int> password,
    required Uint8List salt,
    required int iterations,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, password);
    final blockCount = (keyLength + 31) ~/ 32;
    final result = <int>[];

    for (var block = 1; block <= blockCount; block++) {
      final blockBytes = ByteData(4)..setUint32(0, block);
      var u = hmac.convert([...salt, ...blockBytes.buffer.asUint8List()]).bytes;
      var xor = List<int>.from(u);

      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < xor.length; j++) {
          xor[j] ^= u[j];
        }
      }
      result.addAll(xor);
    }

    return result.sublist(0, keyLength);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
