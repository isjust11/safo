import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/backup/domain/cloud_storage_provider.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

class GoogleDriveCloudProvider implements CloudStorageProvider {
  GoogleDriveCloudProvider({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: const [drive.DriveApi.driveAppdataScope],
            );

  final GoogleSignIn _googleSignIn;

  @override
  Future<bool> isAvailable() async {
    try {
      final account = await _ensureSignedIn();
      return account != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> getAccountLabel() async {
    final user = _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
    return user?.email;
  }

  @override
  Future<void> upload(String remoteName, Uint8List data) async {
    final api = await _driveApi();
    final file = drive.File()
      ..name = remoteName
      ..parents = ['appDataFolder'];

    await api.files.create(
      file,
      uploadMedia: drive.Media(
        Stream.value(data),
        data.length,
      ),
    );
  }

  @override
  Future<Uint8List?> downloadLatest() async {
    final backups = await listBackups();
    if (backups.isEmpty) return null;

    final latest = backups.first;
    final api = await _driveApi();
    final id = latest.remoteId;
    if (id == null) {
      throw CloudStorageException('Không tìm thấy ID bản sao lưu.');
    }

    final media = await api.files.get(
      id,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final bytes = <int>[];
    await for (final chunk in media.stream) {
      bytes.addAll(chunk);
    }
    return Uint8List.fromList(bytes);
  }

  @override
  Future<List<BackupMetadata>> listBackups() async {
    final api = await _driveApi();
    final response = await api.files.list(
      spaces: 'appDataFolder',
      q: "name contains '${AppConstants.backupFilePrefix}' and trashed = false",
      orderBy: 'createdTime desc',
      $fields: 'files(id,name,size,createdTime)',
    );

    final files = response.files ?? [];
    return files
        .where((f) => f.name != null && f.name!.startsWith(AppConstants.backupFilePrefix))
        .map(
          (f) => BackupMetadata(
            name: f.name!,
            size: int.tryParse(f.size ?? '0') ?? 0,
            createdAt: f.createdTime ?? DateTime.fromMillisecondsSinceEpoch(0),
            remoteId: f.id,
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteBackup(String remoteName, {String? remoteId}) async {
    final api = await _driveApi();
    if (remoteId != null) {
      await api.files.delete(remoteId);
      return;
    }

    final backups = await listBackups();
    final match = backups.where((b) => b.name == remoteName).firstOrNull;
    if (match?.remoteId != null) {
      await api.files.delete(match!.remoteId!);
    }
  }

  Future<GoogleSignInAccount?> _ensureSignedIn() async {
    var account = _googleSignIn.currentUser;
    account ??= await _googleSignIn.signInSilently();
    account ??= await _googleSignIn.signIn();
    return account;
  }

  Future<drive.DriveApi> _driveApi() async {
    final account = await _ensureSignedIn();
    if (account == null) {
      throw CloudStorageException(
        'Chưa đăng nhập Google. Vui lòng đăng nhập để sao lưu.',
      );
    }

    final client = await _googleSignIn.authenticatedClient();
    if (client == null) {
      throw CloudStorageException(
        'Phiên Google đã hết hạn. Vui lòng đăng nhập lại.',
      );
    }

    return drive.DriveApi(client);
  }
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
