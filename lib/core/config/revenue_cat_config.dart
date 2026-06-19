import 'package:safo/core/config/app_env.dart';

/// @deprecated Prefer [AppEnv] — giữ để tương thích code Phase 4.
class RevenueCatConfig {
  RevenueCatConfig._();

  static String? get platformApiKey => AppEnv.revenueCatPlatformKey;

  static bool get isConfigured => AppEnv.isRevenueCatConfigured;

  static bool get useDebugFallback => AppEnv.useRevenueCatDebugFallback;

  static const devPremiumOverride = AppEnv.devPremiumOverride;

  static const androidApiKey = AppEnv.revenueCatAndroidKey;
  static const iosApiKey = AppEnv.revenueCatIosKey;
}
