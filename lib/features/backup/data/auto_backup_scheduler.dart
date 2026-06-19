import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/backup/data/auto_backup_callback.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

class AutoBackupScheduler {
  AutoBackupScheduler(this._prefs);

  final SharedPreferences _prefs;
  bool _workmanagerInitialized = false;

  bool get isEnabled => _prefs.getBool(autoBackupEnabledKey) ?? false;

  bool get hasPendingBackup => _prefs.getBool(pendingAutoBackupKey) ?? false;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(autoBackupEnabledKey, enabled);
    if (enabled) {
      await registerPeriodicBackup();
    } else {
      await cancelPeriodicBackup();
    }
  }

  Future<void> registerPeriodicBackup() async {
    if (!_workmanagerInitialized) {
      await Workmanager().initialize(autoBackupCallbackDispatcher);
      _workmanagerInitialized = true;
    }

    await Workmanager().registerPeriodicTask(
      autoBackupTaskName,
      autoBackupTaskName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
  }

  Future<void> cancelPeriodicBackup() async {
    if (!_workmanagerInitialized) return;
    await Workmanager().cancelByUniqueName(autoBackupTaskName);
  }

  Future<void> markPendingBackup() async {
    await _prefs.setBool(pendingAutoBackupKey, true);
  }

  Future<void> clearPendingBackup() async {
    await _prefs.setBool(pendingAutoBackupKey, false);
  }

  static String backupFileName() {
    final ts = DateTime.now().toUtc().millisecondsSinceEpoch;
    return '${AppConstants.backupFilePrefix}$ts.enc';
  }
}
