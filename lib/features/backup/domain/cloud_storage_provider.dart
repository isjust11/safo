import 'dart:io';
import 'dart:typed_data';

import 'package:safo/features/backup/data/cloud/google_drive_cloud_provider.dart';
import 'package:safo/features/backup/data/cloud/icloud_cloud_provider.dart';
import 'package:safo/features/backup/data/cloud/unavailable_cloud_provider.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

abstract class CloudStorageProvider {
  Future<bool> isAvailable();

  Future<String?> getAccountLabel();

  Future<void> upload(String remoteName, Uint8List data);

  Future<Uint8List?> downloadLatest();

  Future<List<BackupMetadata>> listBackups();

  Future<void> deleteBackup(String remoteName, {String? remoteId});

  static CloudStorageProvider forPlatform() {
    if (Platform.isAndroid) {
      return GoogleDriveCloudProvider();
    }
    if (Platform.isIOS) {
      return ICloudCloudProvider();
    }
    return UnavailableCloudProvider();
  }
}

class CloudStorageException implements Exception {
  CloudStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}
