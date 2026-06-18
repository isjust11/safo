import 'dart:typed_data';

import 'package:safo/features/backup/domain/cloud_storage_provider.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

class UnavailableCloudProvider implements CloudStorageProvider {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<String?> getAccountLabel() async => null;

  @override
  Future<void> upload(String remoteName, Uint8List data) {
    throw CloudStorageException(
      'Sao lưu đám mây chỉ hỗ trợ trên Android và iOS.',
    );
  }

  @override
  Future<Uint8List?> downloadLatest() async {
    throw CloudStorageException(
      'Sao lưu đám mây chỉ hỗ trợ trên Android và iOS.',
    );
  }

  @override
  Future<List<BackupMetadata>> listBackups() async => [];

  @override
  Future<void> deleteBackup(String remoteName, {String? remoteId}) async {}
}
