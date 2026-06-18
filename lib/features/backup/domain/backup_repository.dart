import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

abstract class BackupRepository {
  Future<DateTime?> getLastBackupAt();

  Future<List<BackupMetadata>> listCloudBackups();

  Future<String?> getCloudAccountLabel();

  Future<bool> isCloudAvailable();

  Future<void> backupNow({void Function(double progress)? onProgress});

  Future<void> restoreLatest({
    required String pin,
    void Function(double progress)? onProgress,
  });
}
