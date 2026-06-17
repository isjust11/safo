import 'package:isar/isar.dart';

part 'app_settings_entity.g.dart';

@collection
class AppSettingsEntity {
  Id id = 1;

  int autoLockSeconds = 60;
  bool biometricEnabled = false;
  DateTime? lastBackupAt;
}
