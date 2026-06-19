import 'package:equatable/equatable.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:safo/core/constants/app_constants.dart';

enum SubscriptionStatus { idle, loading, purchasing, restoring, success, error }

class SubscriptionState extends Equatable {
  const SubscriptionState({
    this.status = SubscriptionStatus.idle,
    this.isPremium = false,
    this.isStoreConfigured = false,
    this.useDebugPreview = false,
    this.offerings,
    this.errorMessage,
    this.purchaseSucceeded = false,
  });

  final SubscriptionStatus status;
  final bool isPremium;
  final bool isStoreConfigured;
  final bool useDebugPreview;
  final Offerings? offerings;
  final String? errorMessage;
  final bool purchaseSucceeded;

  bool get isBusy =>
      status == SubscriptionStatus.loading ||
      status == SubscriptionStatus.purchasing ||
      status == SubscriptionStatus.restoring;

  Package? get annualPackage => _findPackage(PackageType.annual, AppConstants.productAnnual);

  Package? get lifetimePackage =>
      _findPackage(PackageType.lifetime, AppConstants.productLifetime);

  Package? _findPackage(PackageType type, String productId) {
    final current = offerings?.current;
    if (current == null) return null;

    if (type == PackageType.annual && current.annual != null) {
      return current.annual;
    }
    if (type == PackageType.lifetime && current.lifetime != null) {
      return current.lifetime;
    }

    for (final package in current.availablePackages) {
      if (package.packageType == type ||
          package.storeProduct.identifier == productId) {
        return package;
      }
    }
    return null;
  }

  SubscriptionState copyWith({
    SubscriptionStatus? status,
    bool? isPremium,
    bool? isStoreConfigured,
    bool? useDebugPreview,
    Offerings? offerings,
    String? errorMessage,
    bool? purchaseSucceeded,
    bool clearError = false,
    bool clearPurchaseSuccess = false,
  }) {
    return SubscriptionState(
      status: status ?? this.status,
      isPremium: isPremium ?? this.isPremium,
      isStoreConfigured: isStoreConfigured ?? this.isStoreConfigured,
      useDebugPreview: useDebugPreview ?? this.useDebugPreview,
      offerings: offerings ?? this.offerings,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      purchaseSucceeded: clearPurchaseSuccess
          ? false
          : (purchaseSucceeded ?? this.purchaseSucceeded),
    );
  }

  @override
  List<Object?> get props => [
        status,
        isPremium,
        isStoreConfigured,
        useDebugPreview,
        offerings,
        errorMessage,
        purchaseSucceeded,
      ];
}
