import 'package:isar/isar.dart';
import 'package:safo/data/local/schemas/document_entity.dart';

class DocumentDao {
  DocumentDao(this._isar);

  final Isar _isar;

  Future<DocumentEntity> insert(DocumentEntity entity) async {
    await _isar.writeTxn(() async {
      await _isar.documentEntitys.put(entity);
    });
    return entity;
  }

  Future<DocumentEntity?> getByUuid(String uuid) {
    return _isar.documentEntitys.filter().uuidEqualTo(uuid).findFirst();
  }

  Future<List<DocumentEntity>> getAll() {
    return _isar.documentEntitys.where().sortByCreatedAtDesc().findAll();
  }

  Stream<List<DocumentEntity>> watchAll() {
    return _isar.documentEntitys
        .where()
        .sortByCreatedAtDesc()
        .watch(fireImmediately: true);
  }

  Future<void> updateTitle(String uuid, String title) async {
    await _isar.writeTxn(() async {
      final entity = await getByUuid(uuid);
      if (entity == null) return;
      entity.title = title;
      entity.updatedAt = DateTime.now();
      await _isar.documentEntitys.put(entity);
    });
  }

  Future<void> delete(String uuid) async {
    await _isar.writeTxn(() async {
      final entity = await getByUuid(uuid);
      if (entity == null) return;
      await _isar.documentEntitys.delete(entity.id);
    });
  }

  Future<void> clearAll() async {
    await _isar.writeTxn(() async {
      await _isar.documentEntitys.clear();
    });
  }
}
