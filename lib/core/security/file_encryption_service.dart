import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:safo/core/crypto/aes_service.dart';

class FileEncryptionService {
  FileEncryptionService(this._aesService);

  final AesService _aesService;
  Directory? _documentsDir;

  Future<Directory> get documentsDir async {
    _documentsDir ??= await getApplicationDocumentsDirectory();
    return _documentsDir!;
  }

  Future<String> saveRawEncryptedFile(Uint8List encryptedBytes, String relativePath) async {
    final dir = await documentsDir;
    final file = File('${dir.path}/$relativePath');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(encryptedBytes);
    return file.path;
  }

  Future<String> saveEncryptedFile(Uint8List plainBytes, String relativePath) async {
    final dir = await documentsDir;
    final file = File('${dir.path}/$relativePath');
    await file.parent.create(recursive: true);
    final encrypted = _aesService.encryptFilePayload(plainBytes, _requireKey());
    await file.writeAsBytes(encrypted);
    return file.path;
  }

  Future<Uint8List> readEncryptedFile(String path) async {
    final file = File(path);
    final encrypted = await file.readAsBytes();
    return _aesService.decryptFilePayload(encrypted, _requireKey());
  }

  Uint8List encryptBytes(Uint8List plain, Uint8List vaultDataKey) {
    return _aesService.encryptFilePayload(plain, vaultDataKey);
  }

  Uint8List decryptBytes(Uint8List encrypted, Uint8List vaultDataKey) {
    return _aesService.decryptFilePayload(encrypted, vaultDataKey);
  }

  void setSessionKey(Uint8List? key) {
    _sessionKey = key;
  }

  Uint8List? _sessionKey;

  Uint8List _requireKey() {
    final key = _sessionKey;
    if (key == null) {
      throw StateError('Vault is locked');
    }
    return key;
  }
}
