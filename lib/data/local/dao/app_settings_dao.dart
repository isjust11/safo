import 'package:isar/isar.dart';
import 'package:safo/data/local/schemas/app_settings_entity.dart';

class AppSettingsDao {
  AppSettingsDao(this._isar);

  final Isar _isar;

  Future<AppSettingsEntity> getOrCreate() async {
    final existing = await _isar.appSettingsEntitys.get(1);
    if (existing != null) return existing;
    final settings = AppSettingsEntity();
    await _isar.writeTxn(() async {
      await _isar.appSettingsEntitys.put(settings);
    });
    return settings;
  }

  Future<DateTime?> getLastBackupAt() async {
    final settings = await getOrCreate();
    return settings.lastBackupAt;
  }

  Future<void> setLastBackupAt(DateTime at) async {
    await _isar.writeTxn(() async {
      final settings = await getOrCreate();
      settings.lastBackupAt = at;
      await _isar.appSettingsEntitys.put(settings);
    });
  }
}
