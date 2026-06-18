import 'dart:io';
import 'dart:typed_data';

import 'package:icloud_storage/icloud_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/backup/domain/cloud_storage_provider.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

class ICloudCloudProvider implements CloudStorageProvider {
  ICloudCloudProvider({String? containerId})
      : _containerId = containerId ?? 'iCloud.com.hungvv.safo';

  static const _backupFolder = 'backups';

  final String _containerId;

  @override
  Future<bool> isAvailable() async {
    try {
      await ICloudStorage.gather(containerId: _containerId);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> getAccountLabel() async {
    final available = await isAvailable();
    return available ? 'iCloud' : null;
  }

  @override
  Future<void> upload(String remoteName, Uint8List data) async {
    final dir = await getTemporaryDirectory();
    final localFile = File('${dir.path}/$remoteName');
    await localFile.writeAsBytes(data);

    await ICloudStorage.upload(
      containerId: _containerId,
      filePath: localFile.path,
      destinationRelativePath: '$_backupFolder/$remoteName',
    );
  }

  @override
  Future<Uint8List?> downloadLatest() async {
    final backups = await listBackups();
    if (backups.isEmpty) return null;

    final latest = backups.first;
    final dir = await getTemporaryDirectory();
    final localPath = '${dir.path}/${latest.name}';

    await ICloudStorage.download(
      containerId: _containerId,
      relativePath: '$_backupFolder/${latest.name}',
      destinationFilePath: localPath,
    );

    final file = File(localPath);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<List<BackupMetadata>> listBackups() async {
    try {
      final files = await ICloudStorage.gather(containerId: _containerId);

      return files
          .where(
            (f) =>
                f.relativePath.startsWith('$_backupFolder/') &&
                f.relativePath
                    .split('/')
                    .last
                    .startsWith(AppConstants.backupFilePrefix),
          )
          .map((f) {
            final name = f.relativePath.split('/').last;
            final createdAt = _parseTimestampFromName(name) ?? f.creationDate;
            return BackupMetadata(
              name: name,
              size: f.sizeInBytes,
              createdAt: createdAt,
            );
          })
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      throw CloudStorageException(
        'Không thể truy cập iCloud. Kiểm tra đăng nhập iCloud trong Cài đặt.',
      );
    }
  }

  @override
  Future<void> deleteBackup(String remoteName, {String? remoteId}) async {
    await ICloudStorage.delete(
      containerId: _containerId,
      relativePath: '$_backupFolder/$remoteName',
    );
  }

  DateTime? _parseTimestampFromName(String name) {
    if (!name.startsWith(AppConstants.backupFilePrefix)) return null;
    final suffix = name
        .substring(AppConstants.backupFilePrefix.length)
        .replaceAll('.enc', '');
    final ms = int.tryParse(suffix);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
  }
}
