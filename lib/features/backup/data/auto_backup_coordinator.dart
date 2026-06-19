import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/core/subscription/feature_gate_service.dart';
import 'package:safo/features/backup/data/auto_backup_scheduler.dart';
import 'package:safo/features/backup/domain/backup_repository.dart';

/// Chạy backup pending khi app mở và vault đã unlock bằng PIN.
class AutoBackupCoordinator {
  AutoBackupCoordinator({
    required AutoBackupScheduler scheduler,
    required BackupRepository backupRepository,
    required FeatureGateService featureGate,
    required KeySessionManager keySessionManager,
  })  : _scheduler = scheduler,
        _backupRepository = backupRepository,
        _featureGate = featureGate,
        _keySessionManager = keySessionManager;

  final AutoBackupScheduler _scheduler;
  final BackupRepository _backupRepository;
  final FeatureGateService _featureGate;
  final KeySessionManager _keySessionManager;

  Future<void> onAppResumed() async {
    if (!_scheduler.hasPendingBackup) return;
    if (!_scheduler.isEnabled) return;
    if (!await _featureGate.canAutoBackup()) return;
    if (!_keySessionManager.isUnlocked) return;
    if (_keySessionManager.recoveryKey == null) return;

    try {
      await _backupRepository.backupNow();
      await _scheduler.clearPendingBackup();
    } catch (_) {
      // Giữ pending — thử lại lần mở app sau.
    }
  }
}
