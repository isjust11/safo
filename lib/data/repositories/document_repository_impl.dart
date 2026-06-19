import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/security/field_encryption_service.dart';
import 'package:safo/core/security/file_encryption_service.dart';
import 'package:safo/data/local/isar_service.dart';
import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_metadata.dart';
import 'package:safo/domain/entities/document_content_type.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:uuid/uuid.dart';
import 'package:safo/core/subscription/feature_gate_service.dart';
import 'package:safo/domain/exceptions/document_limit_exception.dart';

class DocumentRepositoryImpl implements DocumentRepository {
  DocumentRepositoryImpl(
    this._isarService,
    this._fileEncryptionService,
    this._fieldEncryptionService,
    this._featureGate,
  );

  final IsarService _isarService;
  final FileEncryptionService _fileEncryptionService;
  final FieldEncryptionService _fieldEncryptionService;
  final FeatureGateService _featureGate;
  final _uuid = const Uuid();

  @override
  Future<DocumentEntity> create({
    required String title,
    required DocumentType type,
    required Uint8List frontBytes,
    Uint8List? backBytes,
  }) async {
    final count = (await _isarService.documentDao.getAll()).length;
    if (!await _featureGate.canAddDocument(count)) {
      throw const DocumentLimitException();
    }

    final id = _uuid.v4();
    final frontPath = await _saveEncryptedImage(
      frontBytes,
      '${AppConstants.vaultFilesDir}/$id.enc',
    );
    final frontThumbPath = await _saveThumbnail(
      frontBytes,
      '${AppConstants.vaultThumbsDir}/${id}_thumb.enc',
    );

    String? backPath;
    String? backThumbPath;
    if (backBytes != null) {
      backPath = await _saveEncryptedImage(
        backBytes,
        '${AppConstants.vaultFilesDir}/${id}_back.enc',
      );
      backThumbPath = await _saveThumbnail(
        backBytes,
        '${AppConstants.vaultThumbsDir}/${id}_back_thumb.enc',
      );
    }

    final metadata = DocumentMetadata.detect(
      front: frontBytes,
      back: backBytes,
    );

    final now = DateTime.now();
    final entity = DocumentEntity()
      ..uuid = id
      ..title = _fieldEncryptionService.encryptString(title)
      ..type = type
      ..createdAt = now
      ..updatedAt = now
      ..encryptedFilePath = frontPath
      ..encryptedThumbPath = frontThumbPath
      ..encryptedBackFilePath = backPath
      ..encryptedBackThumbPath = backThumbPath
      ..metadataJson = _fieldEncryptionService.encryptString(
        metadata.toJsonString(),
      );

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

    for (final path in [
      entity.encryptedFilePath,
      entity.encryptedThumbPath,
      entity.encryptedBackFilePath,
      entity.encryptedBackThumbPath,
    ]) {
      if (path == null) continue;
      final file = File(path);
      if (await file.exists()) await file.delete();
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
  Future<Uint8List> decryptFile(
    String uuid, {
    DocumentSide side = DocumentSide.front,
  }) async {
    final entity = await _isarService.documentDao.getByUuid(uuid);
    if (entity == null) throw StateError('Document not found');

    final path = side == DocumentSide.front
        ? entity.encryptedFilePath
        : entity.encryptedBackFilePath;

    if (path == null) {
      throw StateError('Side ${side.name} not found');
    }
    return _fileEncryptionService.readEncryptedFile(path);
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

  @override
  Future<bool> hasBackSide(String uuid) async {
    final entity = await _isarService.documentDao.getByUuid(uuid);
    return entity?.encryptedBackFilePath != null;
  }

  @override
  DocumentMetadata? parseMetadata(DocumentEntity entity) {
    final json = entity.metadataJson;
    if (json == null || json.isEmpty) return null;
    try {
      return DocumentMetadata.fromJsonString(json);
    } catch (_) {
      return null;
    }
  }

  Future<String> _saveEncryptedImage(
    Uint8List bytes,
    String relativePath,
  ) {
    return _fileEncryptionService.saveEncryptedFile(bytes, relativePath);
  }

  Future<String?> _saveThumbnail(Uint8List bytes, String relativePath) async {
    final thumbBytes = await _generateThumbnail(bytes);
    if (thumbBytes == null) return null;
    return _fileEncryptionService.saveEncryptedFile(thumbBytes, relativePath);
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
    if (isPdfBytes(fileBytes)) return null;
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
