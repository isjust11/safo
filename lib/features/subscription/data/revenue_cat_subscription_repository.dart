import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:safo/core/config/revenue_cat_config.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RevenueCatSubscriptionRepository implements SubscriptionRepository {
  RevenueCatSubscriptionRepository(this._prefs);

  static const _cacheKey = 'premium_status_cache';

  final SharedPreferences _prefs;
  final _premiumController = StreamController<bool>.broadcast();
  bool _initialized = false;

  @override
  bool get isStoreConfigured => RevenueCatConfig.isConfigured;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    if (RevenueCatConfig.devPremiumOverride) {
      await _prefs.setBool(_cacheKey, true);
      _premiumController.add(true);
      _initialized = true;
      return;
    }

    final apiKey = RevenueCatConfig.platformApiKey;
    if (apiKey == null) {
      _initialized = true;
      return;
    }

    await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);
    await Purchases.configure(PurchasesConfiguration(apiKey));

    Purchases.addCustomerInfoUpdateListener((info) {
      unawaited(_syncPremiumFromCustomerInfo(info));
    });

    try {
      final info = await Purchases.getCustomerInfo();
      await _syncPremiumFromCustomerInfo(info);
    } catch (_) {
      // Offline — dùng cache local.
    }

    _initialized = true;
  }

  @override
  Future<bool> isPremium() async {
    if (RevenueCatConfig.devPremiumOverride) return true;

    if (!RevenueCatConfig.isConfigured) {
      return _prefs.getBool(_cacheKey) ?? false;
    }

    try {
      final info = await Purchases.getCustomerInfo();
      return _syncPremiumFromCustomerInfo(info);
    } catch (_) {
      return _prefs.getBool(_cacheKey) ?? false;
    }
  }

  @override
  Stream<bool> watchPremium() async* {
    yield await isPremium();
    yield* _premiumController.stream;
  }

  @override
  Future<Offerings?> getOfferings() async {
    if (!RevenueCatConfig.isConfigured) return null;
    try {
      return await Purchases.getOfferings();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> purchase(Package package) async {
    if (!RevenueCatConfig.isConfigured) {
      throw SubscriptionException(
        'RevenueCat chưa được cấu hình. Thêm API key qua --dart-define.',
      );
    }

    try {
      final customerInfo = await Purchases.purchasePackage(package);
      return _syncPremiumFromCustomerInfo(customerInfo);
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return false;
      }
      throw SubscriptionException(_purchaseErrorMessage(code));
    }
  }

  @override
  Future<bool> restorePurchases() async {
    if (!RevenueCatConfig.isConfigured) {
      throw SubscriptionException('RevenueCat chưa được cấu hình.');
    }

    try {
      final info = await Purchases.restorePurchases();
      return _syncPremiumFromCustomerInfo(info);
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      throw SubscriptionException(_purchaseErrorMessage(code));
    }
  }

  @override
  void dispose() {
    _premiumController.close();
  }

  @override
  Future<void> grantDebugPremium() async {
    if (!RevenueCatConfig.useDebugFallback) {
      throw SubscriptionException(
        'Chỉ dùng khi chưa cấu hình RevenueCat (debug build).',
      );
    }
    await _prefs.setBool(_cacheKey, true);
    _premiumController.add(true);
  }

  @override
  Future<void> revokeDebugPremium() async {
    if (RevenueCatConfig.isConfigured) return;
    await _prefs.setBool(_cacheKey, false);
    _premiumController.add(false);
  }

  Future<bool> _syncPremiumFromCustomerInfo(CustomerInfo info) async {
    final premium = _hasPremiumEntitlement(info);
    await _prefs.setBool(_cacheKey, premium);
    _premiumController.add(premium);
    return premium;
  }

  bool _hasPremiumEntitlement(CustomerInfo info) {
    return info.entitlements.all[AppConstants.premiumEntitlementId]?.isActive ??
        false;
  }

  String _purchaseErrorMessage(PurchasesErrorCode code) {
    return switch (code) {
      PurchasesErrorCode.purchaseNotAllowedError =>
        'Thiết bị không cho phép mua hàng.',
      PurchasesErrorCode.productNotAvailableForPurchaseError =>
        'Sản phẩm chưa khả dụng trên cửa hàng.',
      PurchasesErrorCode.networkError =>
        'Lỗi mạng. Kiểm tra kết nối và thử lại.',
      _ => 'Không thể hoàn tất giao dịch.',
    };
  }
}
