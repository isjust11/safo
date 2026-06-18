import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/security/backup_manifest_validator.dart';

void main() {
  group('BackupManifestValidator', () {
    Archive buildArchive({
      required Map<String, dynamic> manifest,
      List<int> fileBytes = const [1, 2, 3],
    }) {
      final archive = Archive();
      archive.addFile(
        ArchiveFile(
          'manifest.json',
          utf8.encode(jsonEncode(manifest)).length,
          utf8.encode(jsonEncode(manifest)),
        ),
      );
      archive.addFile(
        ArchiveFile('files/doc-1.enc', fileBytes.length, fileBytes),
      );
      return archive;
    }

    test('accepts matching checksum and version', () {
      final filesOnly = Archive()
        ..addFile(ArchiveFile('files/doc-1.enc', 3, [1, 2, 3]));
      final checksum = BackupManifestValidator.computeFilesChecksum(filesOnly);

      final manifest = {
        'version': AppConstants.backupVersion,
        'checksumSha256': checksum,
      };
      final archive = buildArchive(manifest: manifest);

      expect(
        () => BackupManifestValidator.validate(manifest, archive),
        returnsNormally,
      );
    });

    test('rejects unsupported backup version', () {
      final manifest = {
        'version': 99,
        'checksumSha256': 'abc',
      };
      final archive = buildArchive(manifest: manifest);

      expect(
        () => BackupManifestValidator.validate(manifest, archive),
        throwsA(
          predicate<FormatException>(
            (e) => e.message == 'Unsupported backup version',
          ),
        ),
      );
    });

    test('rejects checksum mismatch', () {
      final manifest = {
        'version': AppConstants.backupVersion,
        'checksumSha256': 'deadbeef',
      };
      final archive = buildArchive(manifest: manifest);

      expect(
        () => BackupManifestValidator.validate(manifest, archive),
        throwsA(
          predicate<FormatException>(
            (e) => e.message == 'Backup checksum mismatch',
          ),
        ),
      );
    });
  });
}
