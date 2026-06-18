import 'dart:typed_data';

import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_metadata.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/domain/entities/document_type.dart';

abstract class DocumentRepository {
  Future<DocumentEntity> create({
    required String title,
    required DocumentType type,
    required Uint8List frontBytes,
    Uint8List? backBytes,
  });

  Future<void> updateTitle(String uuid, String title);
  Future<void> delete(String uuid);
  Future<List<DocumentEntity>> getAll();
  Stream<List<DocumentEntity>> watchAll();

  Future<Uint8List> decryptFile(
    String uuid, {
    DocumentSide side = DocumentSide.front,
  });

  Future<Uint8List?> decryptThumb(String uuid);
  Future<bool> hasBackSide(String uuid);
  DocumentMetadata? parseMetadata(DocumentEntity entity);
}
