import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/security/backup_manifest_validator.dart';
import 'package:safo/core/crypto/aes_service.dart';
import 'package:safo/core/crypto/key_hierarchy.dart';
import 'package:safo/core/crypto/pbkdf2_service.dart';
import 'package:safo/core/security/file_encryption_service.dart';
import 'package:safo/core/security/secure_storage_service.dart';
import 'package:safo/data/local/isar_service.dart';
import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_type.dart';

class RecoveryExportService {
  RecoveryExportService(this._aesService, this._keyHierarchy);

  final AesService _aesService;
  final KeyHierarchy _keyHierarchy;

  Future<Uint8List> buildBackupEnc({
    required Uint8List vaultDataKey,
    required Uint8List recoveryKey,
    required SecureStorageService secureStorage,
    required IsarService isarService,
    required FileEncryptionService fileEncryptionService,
  }) async {
    final recoverySalt = await secureStorage.getRecoverySalt();
    if (recoverySalt == null) {
      throw const FormatException('Missing recovery salt');
    }

    final wrappedVdk = _keyHierarchy.wrapVaultDataKey(vaultDataKey, recoveryKey);
    final documents = await isarService.documentDao.getAll();
    final documentsJson = documents
        .map(
          (doc) => {
            'uuid': doc.uuid,
            'title': doc.title,
            'type': doc.type.name,
            'createdAt': doc.createdAt.toIso8601String(),
            'updatedAt': doc.updatedAt.toIso8601String(),
            'encryptedFilePath': doc.encryptedFilePath,
            'encryptedThumbPath': doc.encryptedThumbPath,
            'encryptedBackFilePath': doc.encryptedBackFilePath,
            'encryptedBackThumbPath': doc.encryptedBackThumbPath,
            'metadataJson': doc.metadataJson,
          },
        )
        .toList();

    final archive = Archive();
    _addDocumentFiles(archive, documents);

    final checksumSha256 = BackupManifestValidator.computeFilesChecksum(archive);
    final manifest = {
      'version': AppConstants.backupVersion,
      'recovery_salt': base64Encode(recoverySalt),
      'kdf_iterations': AppConstants.pbkdf2Iterations,
      'wrapped_vdk': base64Encode(wrappedVdk),
      'checksumSha256': checksumSha256,
      'documents': documentsJson,
    };

    final finalArchive = Archive();
    finalArchive.addFile(
      ArchiveFile(
        'manifest.json',
        utf8.encode(jsonEncode(manifest)).length,
        utf8.encode(jsonEncode(manifest)),
      ),
    );
    for (final file in archive.files) {
      finalArchive.addFile(file);
    }

    final encoded = ZipEncoder().encode(finalArchive);
    final zipBytes = Uint8List.fromList(encoded);
    return _aesService.encryptBytes(zipBytes, recoveryKey);
  }

  Future<void> restoreFromBackupEnc({
    required Uint8List backupEnc,
    required String pin,
    required SecureStorageService secureStorage,
    required Pbkdf2Service pbkdf2Service,
    required KeyHierarchy keyHierarchy,
    required IsarService isarService,
    required FileEncryptionService fileEncryptionService,
    required Future<void> Function(Uint8List vdk, Uint8List recoveryKey) onUnlocked,
  }) async {
    if (backupEnc.length < AppConstants.recoverySaltLength + 28) {
      throw const FormatException('Invalid backup file');
    }

    final recoverySalt = backupEnc.sublist(0, AppConstants.recoverySaltLength);
    final encryptedZip = backupEnc.sublist(AppConstants.recoverySaltLength);
    final recoveryKey = pbkdf2Service.deriveRecoveryKey(pin, recoverySalt);

    Uint8List zipBytes;
    try {
      zipBytes = _aesService.decryptBytes(encryptedZip, recoveryKey);
    } catch (_) {
      throw const FormatException('Incorrect PIN or corrupted backup');
    }

    final archive = ZipDecoder().decodeBytes(zipBytes);
    final manifestFile = archive.files.firstWhere(
      (f) => f.name == 'manifest.json',
      orElse: () => throw const FormatException('Missing manifest'),
    );
    final manifest =
        jsonDecode(utf8.decode(manifestFile.content)) as Map<String, dynamic>;

    BackupManifestValidator.validate(manifest, archive);

    final wrappedVdk = base64Decode(manifest['wrapped_vdk'] as String);
    final vaultDataKey = keyHierarchy.unwrapVaultDataKey(wrappedVdk, recoveryKey);
    final pinHash = pbkdf2Service.hashPin(pin, recoverySalt);

    await secureStorage.saveVaultCredentials(
      pinHash: pinHash,
      recoverySalt: recoverySalt,
      wrappedVdkRecovery: wrappedVdk,
    );

    await isarService.close();
    await onUnlocked(vaultDataKey, recoveryKey);
    await isarService.documentDao.clearAll();

    final documents =
        (manifest['documents'] as List<dynamic>).cast<Map<String, dynamic>>();
    for (final docJson in documents) {
      final uuid = docJson['uuid'] as String;
      final archivePath = 'files/$uuid.enc';
      final fileEntry = archive.files.where((f) => f.name == archivePath).firstOrNull;
      String? savedPath;
      if (fileEntry != null) {
        final relativePath = '${AppConstants.vaultFilesDir}/$uuid.enc';
        savedPath = await fileEncryptionService.saveRawEncryptedFile(
          Uint8List.fromList(fileEntry.content),
          relativePath,
        );
      }

      final backArchivePath = 'files/${uuid}_back.enc';
      final backEntry =
          archive.files.where((f) => f.name == backArchivePath).firstOrNull;
      String? savedBackPath;
      if (backEntry != null) {
        final relativePath = '${AppConstants.vaultFilesDir}/${uuid}_back.enc';
        savedBackPath = await fileEncryptionService.saveRawEncryptedFile(
          Uint8List.fromList(backEntry.content),
          relativePath,
        );
      }

      final entity = DocumentEntity()
        ..uuid = uuid
        ..title = docJson['title'] as String
        ..type = DocumentType.values.byName(docJson['type'] as String)
        ..createdAt = DateTime.parse(docJson['createdAt'] as String)
        ..updatedAt = DateTime.parse(docJson['updatedAt'] as String)
        ..encryptedFilePath = savedPath ?? docJson['encryptedFilePath'] as String?
        ..encryptedThumbPath = docJson['encryptedThumbPath'] as String?
        ..encryptedBackFilePath =
            savedBackPath ?? docJson['encryptedBackFilePath'] as String?
        ..encryptedBackThumbPath =
            docJson['encryptedBackThumbPath'] as String?
        ..metadataJson = docJson['metadataJson'] as String?;

      await isarService.documentDao.insert(entity);
    }
  }

  Future<Uint8List> buildBackupEncWithSaltPrefix({
    required Uint8List vaultDataKey,
    required Uint8List recoveryKey,
    required SecureStorageService secureStorage,
    required IsarService isarService,
    required FileEncryptionService fileEncryptionService,
  }) async {
    final recoverySalt = await secureStorage.getRecoverySalt();
    if (recoverySalt == null) {
      throw const FormatException('Missing recovery salt');
    }

    final inner = await buildBackupEnc(
      vaultDataKey: vaultDataKey,
      recoveryKey: recoveryKey,
      secureStorage: secureStorage,
      isarService: isarService,
      fileEncryptionService: fileEncryptionService,
    );

    final output = Uint8List(recoverySalt.length + inner.length);
    output.setRange(0, recoverySalt.length, recoverySalt);
    output.setRange(recoverySalt.length, output.length, inner);
    return output;
  }

  void _addDocumentFiles(Archive archive, List<DocumentEntity> documents) {
    for (final doc in documents) {
      final filePath = doc.encryptedFilePath;
      if (filePath != null) {
        final file = File(filePath);
        if (file.existsSync()) {
          final bytes = file.readAsBytesSync();
          archive.addFile(
            ArchiveFile('files/${doc.uuid}.enc', bytes.length, bytes),
          );
        }
      }

      final backPath = doc.encryptedBackFilePath;
      if (backPath != null) {
        final backFile = File(backPath);
        if (backFile.existsSync()) {
          final bytes = backFile.readAsBytesSync();
          archive.addFile(
            ArchiveFile('files/${doc.uuid}_back.enc', bytes.length, bytes),
          );
        }
      }
    }
  }

}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
