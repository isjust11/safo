import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:safo/core/constants/app_constants.dart';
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

    final manifest = {
      'version': AppConstants.backupVersion,
      'recovery_salt': base64Encode(recoverySalt),
      'kdf_iterations': AppConstants.pbkdf2Iterations,
      'wrapped_vdk': base64Encode(wrappedVdk),
      'documents': documentsJson,
    };

    final archive = Archive();
    archive.addFile(
      ArchiveFile('manifest.json', utf8.encode(jsonEncode(manifest)).length, utf8.encode(jsonEncode(manifest))),
    );

    for (final doc in documents) {
      final filePath = doc.encryptedFilePath;
      if (filePath != null) {
        final file = File(filePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          archive.addFile(
            ArchiveFile('files/${doc.uuid}.enc', bytes.length, bytes),
          );
        }
      }

      final backPath = doc.encryptedBackFilePath;
      if (backPath != null) {
        final backFile = File(backPath);
        if (await backFile.exists()) {
          final bytes = await backFile.readAsBytes();
          archive.addFile(
            ArchiveFile('files/${doc.uuid}_back.enc', bytes.length, bytes),
          );
        }
      }
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) {
      throw const FormatException('Failed to encode backup archive');
    }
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
    // Salt is inside manifest; first decrypt requires deriving key from PIN after reading manifest.
    // We use a two-step: parse zip from encrypted backup by trying PIN after extracting salt from partial flow.
    // Flow: decrypt backup with recovery key derived from PIN + salt in manifest — chicken and egg.
    // Solution: manifest recovery_salt is stored in backup manifest BEFORE full decrypt — 
    // Standard approach: recovery_salt is OUTSIDE encrypted blob OR embedded in header.
    // Per plan: backup.enc = AES-GCM(RecoveryKey, zip_bytes) and salt is IN manifest inside zip.
    // For restore: user must know PIN; we brute can't without salt. 
    // Fix: store recovery_salt in secure storage during export AND in manifest; on import read salt from 
    // unencrypted prefix OR store salt outside encryption.
    //
    // Plan says: backup.enc = AES-GCM(RecoveryKey, zip) with salt IN manifest.
    // Industry pattern: prepend salt to backup.enc (public metadata).
    // Implementation: backup format = [16 bytes salt][encrypted zip]

    if (backupEnc.length < AppConstants.recoverySaltLength + 28) {
      throw const FormatException('Invalid backup file');
    }

    final recoverySalt = backupEnc.sublist(0, AppConstants.recoverySaltLength);
    final encryptedZip = backupEnc.sublist(AppConstants.recoverySaltLength);
    final recoveryKey = pbkdf2Service.deriveRecoveryKey(pin, recoverySalt);
    final zipBytes = _aesService.decryptBytes(encryptedZip, recoveryKey);
    final archive = ZipDecoder().decodeBytes(zipBytes);

    final manifestFile = archive.files.firstWhere(
      (f) => f.name == 'manifest.json',
      orElse: () => throw const FormatException('Missing manifest'),
    );
    final manifest = jsonDecode(utf8.decode(manifestFile.content)) as Map<String, dynamic>;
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

    final documents = (manifest['documents'] as List<dynamic>).cast<Map<String, dynamic>>();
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

    // Rebuild without salt prefix in inner - inner is full encrypted zip
    // Actually buildBackupEnc returns encrypted zip without salt prefix.
    // Prepend salt for portable restore.
    final output = Uint8List(recoverySalt.length + inner.length);
    output.setRange(0, recoverySalt.length, recoverySalt);
    output.setRange(recoverySalt.length, output.length, inner);
    return output;
  }
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
