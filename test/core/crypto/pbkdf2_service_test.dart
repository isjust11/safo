import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/crypto/aes_service.dart';
import 'package:safo/core/crypto/key_hierarchy.dart';
import 'package:safo/core/crypto/pbkdf2_service.dart';

void main() {
  group('Pbkdf2Service', () {
    final service = Pbkdf2Service();

    test('deriveRecoveryKey is deterministic', () {
      final salt = Uint8List.fromList(List.filled(16, 7));
      final key1 = service.deriveRecoveryKey('1234', salt);
      final key2 = service.deriveRecoveryKey('1234', salt);
      expect(key1, key2);
      expect(key1.length, AppConstants.vaultDataKeyLength);
    });

    test('different PIN yields different key', () {
      final salt = Uint8List.fromList(List.filled(16, 3));
      final key1 = service.deriveRecoveryKey('1234', salt);
      final key2 = service.deriveRecoveryKey('5678', salt);
      expect(key1, isNot(key2));
    });
  });

  group('KeyHierarchy', () {
    final hierarchy = KeyHierarchy(AesService());
    final pbkdf2 = Pbkdf2Service();

    test('wrap and unwrap round-trip', () {
      final salt = Uint8List.fromList(List.filled(16, 1));
      final recoveryKey = pbkdf2.deriveRecoveryKey('1234', salt);
      final vdk = hierarchy.generateVaultDataKey();
      final wrapped = hierarchy.wrapVaultDataKey(vdk, recoveryKey);
      final unwrapped = hierarchy.unwrapVaultDataKey(wrapped, recoveryKey);
      expect(unwrapped, vdk);
    });

    test('wrong PIN fails unwrap', () {
      final salt = Uint8List.fromList(List.filled(16, 2));
      final recoveryKey = pbkdf2.deriveRecoveryKey('1234', salt);
      final wrongKey = pbkdf2.deriveRecoveryKey('9999', salt);
      final vdk = hierarchy.generateVaultDataKey();
      final wrapped = hierarchy.wrapVaultDataKey(vdk, recoveryKey);
      expect(
        () => hierarchy.unwrapVaultDataKey(wrapped, wrongKey),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('AesService file payload', () {
    final aes = AesService();
    final key = Uint8List.fromList(List.filled(32, 9));

    test('encrypt decrypt round-trip', () {
      final plain = Uint8List.fromList([1, 2, 3, 4, 5]);
      final encrypted = aes.encryptFilePayload(plain, key);
      final decrypted = aes.decryptFilePayload(encrypted, key);
      expect(decrypted, plain);
    });

    test('tampered file throws', () {
      final encrypted = aes.encryptFilePayload(Uint8List.fromList([1]), key);
      encrypted[encrypted.length - 1] ^= 0xFF;
      expect(() => aes.decryptFilePayload(encrypted, key), throwsA(isA<Exception>()));
    });
  });
}
