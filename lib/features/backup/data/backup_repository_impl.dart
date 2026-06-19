import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/subscription/feature_gate_service.dart';
import 'package:safo/domain/exceptions/premium_required_exception.dart';
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/data/local/dao/app_settings_dao.dart';
import 'package:safo/data/local/isar_service.dart';
import 'package:safo/features/backup/data/auto_backup_scheduler.dart';
import 'package:safo/features/backup/data/backup_bundle_builder.dart';
import 'package:safo/features/backup/data/backup_bundle_restorer.dart';
import 'package:safo/features/backup/domain/backup_repository.dart';
import 'package:safo/features/backup/domain/cloud_storage_provider.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl({
    required KeySessionManager keySessionManager,
    required IsarService isarService,
    required BackupBundleBuilder bundleBuilder,
    required BackupBundleRestorer bundleRestorer,
    required CloudStorageProvider cloudProvider,
    required FeatureGateService featureGate,
  })  : _keySessionManager = keySessionManager,
        _isarService = isarService,
        _bundleBuilder = bundleBuilder,
        _bundleRestorer = bundleRestorer,
        _cloudProvider = cloudProvider,
        _featureGate = featureGate;

  final KeySessionManager _keySessionManager;
  final IsarService _isarService;
  final BackupBundleBuilder _bundleBuilder;
  final BackupBundleRestorer _bundleRestorer;
  final CloudStorageProvider _cloudProvider;
  final FeatureGateService _featureGate;

  AppSettingsDao? get _settingsDao =>
      _isarService.isOpen ? _isarService.appSettingsDao : null;

  @override
  Future<DateTime?> getLastBackupAt() async {
    return _settingsDao?.getLastBackupAt();
  }

  @override
  Future<List<BackupMetadata>> listCloudBackups() =>
      _cloudProvider.listBackups();

  @override
  Future<String?> getCloudAccountLabel() =>
      _cloudProvider.getAccountLabel();

  @override
  Future<bool> isCloudAvailable() => _cloudProvider.isAvailable();

  @override
  Future<void> backupNow({void Function(double progress)? onProgress}) async {
    if (!await _featureGate.canUseCloudBackup()) {
      throw const PremiumRequiredException('Cloud backup');
    }
    if (!_keySessionManager.isUnlocked) {
      throw StateError('Vault must be unlocked to backup');
    }

    onProgress?.call(0.05);
    final bytes = await _bundleBuilder.build();
    onProgress?.call(0.35);

    final remoteName = AutoBackupScheduler.backupFileName();
    await _cloudProvider.upload(remoteName, bytes);
    onProgress?.call(0.75);

    await _pruneOldBackups();
    onProgress?.call(0.9);

    final dao = _settingsDao;
    if (dao != null) {
      await dao.setLastBackupAt(DateTime.now());
    }

    onProgress?.call(1.0);
  }

  @override
  Future<void> restoreLatest({
    required String pin,
    void Function(double progress)? onProgress,
  }) async {
    if (!await _featureGate.canUseCloudBackup()) {
      throw const PremiumRequiredException('Cloud restore');
    }
    onProgress?.call(0.1);
    final bytes = await _cloudProvider.downloadLatest();
    if (bytes == null) {
      throw CloudStorageException('Không tìm thấy bản sao lưu trên đám mây.');
    }

    onProgress?.call(0.4);
    await _bundleRestorer.restore(bytes, pin);
    onProgress?.call(1.0);
  }

  Future<void> _pruneOldBackups() async {
    final backups = await _cloudProvider.listBackups();
    if (backups.length <= AppConstants.maxCloudBackups) return;

    final toDelete = backups.skip(AppConstants.maxCloudBackups);
    for (final backup in toDelete) {
      await _cloudProvider.deleteBackup(
        backup.name,
        remoteId: backup.remoteId,
      );
    }
  }
}
