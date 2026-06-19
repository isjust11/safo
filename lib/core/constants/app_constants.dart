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

  /// Free tier — tối đa số giấy tờ (Phase 4).
  static const int freeDocumentLimit = 3;

  /// RevenueCat entitlement ID.
  static const String premiumEntitlementId = 'premium';

  /// Store product IDs (khớp RevenueCat / Play / App Store).
  static const String productAnnual = 'safo_annual';
  static const String productLifetime = 'safo_lifetime';

  /// Giá hiển thị trên paywall khi chưa kết nối store (dev preview).
  static const String premiumAnnualPricePreview = '149.000₫/năm';
  static const String premiumLifetimePricePreview = '399.000₫';

  static const String privacyPolicyUrl =
      'https://safefolio.app/privacy';
}
