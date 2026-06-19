import 'dart:io';

import 'package:flutter/foundation.dart';

/// Cấu hình môi trường tập trung — đọc từ `--dart-define`.
///
/// ```bash
/// fvm flutter run --dart-define=APP_ENV=dev
/// fvm flutter run --dart-define=APP_ENV=production \
///   --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx
/// ```
class AppEnv {
  AppEnv._();

  static const appName = 'Safe Folio';
  static const appVersion = '1.0.0';

  /// `dev` | `staging` | `production`
  static const environment =
      String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static const revenueCatAndroidKey =
      String.fromEnvironment('REVENUECAT_ANDROID_KEY');

  static const revenueCatIosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');

  static const devPremiumOverride =
      bool.fromEnvironment('SAFO_DEV_PREMIUM', defaultValue: false);

  static bool get isDev => environment == 'dev';
  static bool get isStaging => environment == 'staging';
  static bool get isProduction => environment == 'production';

  static String? get revenueCatPlatformKey {
    if (Platform.isAndroid && revenueCatAndroidKey.isNotEmpty) {
      return revenueCatAndroidKey;
    }
    if (Platform.isIOS && revenueCatIosKey.isNotEmpty) {
      return revenueCatIosKey;
    }
    return null;
  }

  static bool get isRevenueCatConfigured => revenueCatPlatformKey != null;

  static bool get useRevenueCatDebugFallback =>
      kDebugMode && !isRevenueCatConfigured;

  /// Thông tin hiển thị trong Settings (debug).
  static Map<String, String> get debugSummary => {
        'APP_ENV': environment,
        'Platform': Platform.operatingSystem,
        'RevenueCat': isRevenueCatConfigured ? 'configured' : 'not configured',
        'Dev premium override': devPremiumOverride.toString(),
        'Debug mode': kDebugMode.toString(),
      };
}
