import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:safo/core/constants/app_constants.dart';

class BackupManifestValidator {
  BackupManifestValidator._();

  static String computeFilesChecksum(Archive archive) {
    final fileEntries = archive.files
        .where((f) => f.name.startsWith('files/'))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final digest = sha256.convert(
      fileEntries.expand((f) => f.content).toList(),
    );
    return digest.toString();
  }

  static void validate(Map<String, dynamic> manifest, Archive archive) {
    final version = manifest['version'];
    if (version != AppConstants.backupVersion) {
      throw const FormatException('Unsupported backup version');
    }

    final expectedChecksum = manifest['checksumSha256'] as String?;
    if (expectedChecksum != null) {
      final actual = computeFilesChecksum(archive);
      if (actual != expectedChecksum) {
        throw const FormatException('Backup checksum mismatch');
      }
    }
  }
}
