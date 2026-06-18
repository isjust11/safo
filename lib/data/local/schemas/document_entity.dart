import 'package:isar/isar.dart';
import 'package:safo/domain/entities/document_type.dart';

part 'document_entity.g.dart';

@collection
class DocumentEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String uuid;

  late String title;

  @Enumerated(EnumType.name)
  @Index()
  late DocumentType type;

  @Index()
  late DateTime createdAt;

  late DateTime updatedAt;

  String? encryptedFilePath;
  String? encryptedThumbPath;
  String? encryptedBackFilePath;
  String? encryptedBackThumbPath;
  String? metadataJson;
}
