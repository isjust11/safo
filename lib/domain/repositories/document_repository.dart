import 'dart:typed_data';

import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_type.dart';

abstract class DocumentRepository {
  Future<DocumentEntity> create({
    required String title,
    required DocumentType type,
    required Uint8List fileBytes,
  });

  Future<void> updateTitle(String uuid, String title);
  Future<void> delete(String uuid);
  Future<List<DocumentEntity>> getAll();
  Stream<List<DocumentEntity>> watchAll();
  Future<Uint8List> decryptFile(String uuid);
  Future<Uint8List?> decryptThumb(String uuid);
}
