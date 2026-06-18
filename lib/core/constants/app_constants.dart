class AppConstants {
  AppConstants._();

  static const int pinLength = 4;
  static const int pbkdf2Iterations = 100000;
  static const int recoverySaltLength = 16;
  static const int vaultDataKeyLength = 32;
  static const int defaultAutoLockSeconds = 60;
  static const int maxPinAttempts = 5;
  static const int pinLockoutSeconds = 30;

  static const String backupMagic = 'SFV1';
  static const int backupVersion = 1;
  static const String backupFilePrefix = 'safefolio_backup_v1_';
  static const int maxCloudBackups = 3;

  static const String vaultFilesDir = 'vault/files';
  static const String vaultThumbsDir = 'vault/thumbs';

  /// Giới hạn file import (20 MB).
  static const int maxImportFileBytes = 20 * 1024 * 1024;
}
