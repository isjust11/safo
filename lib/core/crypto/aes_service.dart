import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:safo/core/constants/app_constants.dart';

class AesService {
  static const int ivLength = 12;
  static const int tagLength = 16;

  Uint8List encryptBytes(Uint8List plain, Uint8List key) {
    final iv = enc.IV.fromSecureRandom(ivLength);
    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(key), mode: enc.AESMode.gcm),
    );
    final encrypted = encrypter.encryptBytes(plain, iv: iv);
    final combined = Uint8List(iv.bytes.length + encrypted.bytes.length);
    combined.setRange(0, iv.bytes.length, iv.bytes);
    combined.setRange(iv.bytes.length, combined.length, encrypted.bytes);
    return combined;
  }

  Uint8List decryptBytes(Uint8List encrypted, Uint8List key) {
    if (encrypted.length < ivLength + tagLength) {
      throw const FormatException('Invalid encrypted payload');
    }
    final iv = enc.IV(encrypted.sublist(0, ivLength));
    final cipherText = encrypted.sublist(ivLength);
    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(key), mode: enc.AESMode.gcm),
    );
    return Uint8List.fromList(
      encrypter.decryptBytes(enc.Encrypted(cipherText), iv: iv),
    );
  }

  Uint8List encryptFilePayload(Uint8List plain, Uint8List key) {
    final iv = enc.IV.fromSecureRandom(ivLength);
    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(key), mode: enc.AESMode.gcm),
    );
    final encrypted = encrypter.encryptBytes(plain, iv: iv);
    final magic = utf8.encode(AppConstants.backupMagic);
    final output = Uint8List(magic.length + iv.bytes.length + encrypted.bytes.length);
    output.setRange(0, magic.length, magic);
    output.setRange(magic.length, magic.length + iv.bytes.length, iv.bytes);
    output.setRange(
      magic.length + iv.bytes.length,
      output.length,
      encrypted.bytes,
    );
    return output;
  }

  Uint8List decryptFilePayload(Uint8List encrypted, Uint8List key) {
    final magic = utf8.encode(AppConstants.backupMagic);
    if (encrypted.length < magic.length + ivLength + tagLength) {
      throw const FormatException('Invalid file format');
    }
    for (var i = 0; i < magic.length; i++) {
      if (encrypted[i] != magic[i]) {
        throw const FormatException('Invalid file magic');
      }
    }
    return decryptBytes(encrypted.sublist(magic.length), key);
  }
}
