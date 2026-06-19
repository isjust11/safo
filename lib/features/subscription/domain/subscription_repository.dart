import 'package:purchases_flutter/purchases_flutter.dart';

abstract class SubscriptionRepository {
  Future<void> initialize();

  bool get isStoreConfigured;

  Future<bool> isPremium();

  Stream<bool> watchPremium();

  Future<Offerings?> getOfferings();

  Future<bool> purchase(Package package);

  Future<bool> restorePurchases();

  /// Chỉ khi chưa cấu hình store — bật premium local để test (debug).
  Future<void> grantDebugPremium();

  /// Reset premium local (debug, chưa cấu hình store).
  Future<void> revokeDebugPremium();

  void dispose();
}

class SubscriptionException implements Exception {
  SubscriptionException(this.message);

  final String message;

  @override
  String toString() => message;
}
