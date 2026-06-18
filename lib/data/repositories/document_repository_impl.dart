import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/security/field_encryption_service.dart';
import 'package:safo/core/security/file_encryption_service.dart';
import 'package:safo/data/local/isar_service.dart';
import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:uuid/uuid.dart';

class DocumentRepositoryImpl implements DocumentRepository {
  DocumentRepositoryImpl(
    this._isarService,
    this._fileEncryptionService,
    this._fieldEncryptionService,
  );

  final IsarService _isarService;
  final FileEncryptionService _fileEncryptionService;
  final FieldEncryptionService _fieldEncryptionService;
  final _uuid = const Uuid();

  @override
  Future<DocumentEntity> create({
    required String title,
    required DocumentType type,
    required Uint8List fileBytes,
  }) async {
    final id = _uuid.v4();
    final relativePath = '${AppConstants.vaultFilesDir}/$id.enc';
    final savedPath =
        await _fileEncryptionService.saveEncryptedFile(fileBytes, relativePath);

    final thumbBytes = await _generateThumbnail(fileBytes);
    String? savedThumbPath;
    if (thumbBytes != null) {
      final thumbRelativePath = '${AppConstants.vaultThumbsDir}/${id}_thumb.enc';
      savedThumbPath = await _fileEncryptionService.saveEncryptedFile(
        thumbBytes,
        thumbRelativePath,
      );
    }

    final now = DateTime.now();
    final entity = DocumentEntity()
      ..uuid = id
      ..title = _fieldEncryptionService.encryptString(title)
      ..type = type
      ..createdAt = now
      ..updatedAt = now
      ..encryptedFilePath = savedPath
      ..encryptedThumbPath = savedThumbPath;

    final inserted = await _isarService.documentDao.insert(entity);
    return _decryptEntity(inserted);
  }

  @override
  Future<void> updateTitle(String uuid, String title) async {
    final encrypted = _fieldEncryptionService.encryptString(title);
    await _isarService.documentDao.updateTitle(uuid, encrypted);
  }

  @override
  Future<void> delete(String uuid) async {
    final entity = await _isarService.documentDao.getByUuid(uuid);
    if (entity == null) return;

    final filePath = entity.encryptedFilePath;
    if (filePath != null) {
      final file = File(filePath);
      if (await file.exists()) await file.delete();
    }

    final thumbPath = entity.encryptedThumbPath;
    if (thumbPath != null) {
      final thumb = File(thumbPath);
      if (await thumb.exists()) await thumb.delete();
    }

    await _isarService.documentDao.delete(uuid);
  }

  @override
  Future<List<DocumentEntity>> getAll() async {
    final entities = await _isarService.documentDao.getAll();
    return entities.map(_decryptEntity).toList();
  }

  @override
  Stream<List<DocumentEntity>> watchAll() {
    return _isarService.documentDao.watchAll().map(
          (list) => list.map(_decryptEntity).toList(),
        );
  }

  @override
  Future<Uint8List> decryptFile(String uuid) async {
    final entity = await _isarService.documentDao.getByUuid(uuid);
    if (entity == null || entity.encryptedFilePath == null) {
      throw StateError('Document not found');
    }
    return _fileEncryptionService.readEncryptedFile(entity.encryptedFilePath!);
  }

  @override
  Future<Uint8List?> decryptThumb(String uuid) async {
    final entity = await _isarService.documentDao.getByUuid(uuid);
    if (entity == null || entity.encryptedThumbPath == null) return null;
    try {
      return await _fileEncryptionService
          .readEncryptedFile(entity.encryptedThumbPath!);
    } catch (_) {
      return null;
    }
  }

  DocumentEntity _decryptEntity(DocumentEntity entity) {
    entity.title = _fieldEncryptionService.decryptString(entity.title);
    if (entity.metadataJson != null) {
      entity.metadataJson =
          _fieldEncryptionService.decryptString(entity.metadataJson!);
    }
    return entity;
  }

  Future<Uint8List?> _generateThumbnail(Uint8List fileBytes) async {
    try {
      final decoded = img.decodeImage(fileBytes);
      if (decoded == null) return null;
      final thumb = img.copyResize(decoded, width: 200);
      return Uint8List.fromList(img.encodeJpg(thumb, quality: 75));
    } catch (_) {
      return null;
    }
  }
}
