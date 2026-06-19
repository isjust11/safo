import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

const autoBackupTaskName = 'safoAutoBackup';
const pendingAutoBackupKey = 'pending_auto_backup';
const autoBackupEnabledKey = 'auto_backup_enabled';

/// Top-level entry point cho Workmanager (Phase 4).
@pragma('vm:entry-point')
void autoBackupCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(pendingAutoBackupKey, true);
    return true;
  });
}
