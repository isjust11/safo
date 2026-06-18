import 'package:safo/core/constants/app_constants.dart';

class AutoBackupScheduler {
  /// Placeholder for Phase 4 premium auto-backup via workmanager.
  Future<void> registerPeriodicBackup() async {
    // Premium gate will enable scheduling in Phase 4.
  }

  Future<void> cancelPeriodicBackup() async {}

  static String backupFileName() {
    final ts = DateTime.now().toUtc().millisecondsSinceEpoch;
    return '${AppConstants.backupFilePrefix}$ts.enc';
  }
}
