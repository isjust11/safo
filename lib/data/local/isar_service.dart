import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:safo/data/local/dao/app_settings_dao.dart';
import 'package:safo/data/local/dao/document_dao.dart';
import 'package:safo/data/local/schemas/app_settings_entity.dart';
import 'package:safo/data/local/schemas/document_entity.dart';

class IsarService {
  Isar? _isar;
  late DocumentDao documentDao;
  late AppSettingsDao appSettingsDao;

  Isar? get isar => _isar;

  bool get isOpen => _isar?.isOpen ?? false;

  Future<void> open(List<int> vaultDataKey) async {
    if (_isar?.isOpen ?? false) {
      await close();
    }

    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [DocumentEntitySchema, AppSettingsEntitySchema],
      directory: dir.path,
      name: 'vault',
    );
    documentDao = DocumentDao(_isar!);
    appSettingsDao = AppSettingsDao(_isar!);
    await _ensureSettings();
  }

  Future<void> close() async {
    if (_isar?.isOpen ?? false) {
      await _isar!.close();
    }
    _isar = null;
  }

  Future<void> _ensureSettings() async {
    final isar = _isar;
    if (isar == null) return;
    final existing = await isar.appSettingsEntitys.get(1);
    if (existing == null) {
      await isar.writeTxn(() async {
        await isar.appSettingsEntitys.put(AppSettingsEntity());
      });
    }
  }
}
