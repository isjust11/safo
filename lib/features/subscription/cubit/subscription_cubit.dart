import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:safo/core/config/revenue_cat_config.dart';
import 'package:safo/features/subscription/cubit/subscription_state.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';

class SubscriptionCubit extends Cubit<SubscriptionState> {
  SubscriptionCubit(this._repository) : super(const SubscriptionState());

  final SubscriptionRepository _repository;
  StreamSubscription<bool>? _premiumSub;

  Future<void> initialize() async {
    emit(state.copyWith(status: SubscriptionStatus.loading, clearError: true));
    await _repository.initialize();

    _premiumSub?.cancel();
    _premiumSub = _repository.watchPremium().listen((isPremium) {
      emit(state.copyWith(isPremium: isPremium));
    });

    final offerings = await _repository.getOfferings();
    emit(
      state.copyWith(
        status: SubscriptionStatus.idle,
        offerings: offerings,
        isPremium: await _repository.isPremium(),
        isStoreConfigured: _repository.isStoreConfigured,
        useDebugPreview: RevenueCatConfig.useDebugFallback,
      ),
    );
  }

  /// Kích hoạt Premium local — dùng khi chưa cấu hình RevenueCat (debug).
  Future<bool> grantDebugPremium() async {
    emit(state.copyWith(
      status: SubscriptionStatus.purchasing,
      clearError: true,
      clearPurchaseSuccess: true,
    ));
    try {
      await _repository.grantDebugPremium();
      emit(state.copyWith(
        status: SubscriptionStatus.success,
        isPremium: true,
        purchaseSucceeded: true,
      ));
      return true;
    } on SubscriptionException catch (e) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: e.message,
      ));
      return false;
    }
  }

  Future<void> revokeDebugPremium() async {
    await _repository.revokeDebugPremium();
    emit(state.copyWith(isPremium: false));
  }

  Future<bool> purchaseAnnual() async {
    final package = state.annualPackage;
    if (package == null) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: 'Gói annual chưa khả dụng.',
      ));
      return false;
    }
    return _purchase(package);
  }

  Future<bool> purchaseLifetime() async {
    final package = state.lifetimePackage;
    if (package == null) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: 'Gói lifetime chưa khả dụng.',
      ));
      return false;
    }
    return _purchase(package);
  }

  Future<bool> _purchase(Package package) async {
    emit(state.copyWith(
      status: SubscriptionStatus.purchasing,
      clearError: true,
      clearPurchaseSuccess: true,
    ));

    try {
      final success = await _repository.purchase(package);
      if (success) {
        emit(state.copyWith(
          status: SubscriptionStatus.success,
          isPremium: true,
          purchaseSucceeded: true,
        ));
        return true;
      }
      emit(state.copyWith(status: SubscriptionStatus.idle));
      return false;
    } on SubscriptionException catch (e) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: e.message,
      ));
      return false;
    } catch (_) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: 'Không thể hoàn tất giao dịch.',
      ));
      return false;
    }
  }

  Future<bool> restorePurchases() async {
    emit(state.copyWith(
      status: SubscriptionStatus.restoring,
      clearError: true,
      clearPurchaseSuccess: true,
    ));

    try {
      final restored = await _repository.restorePurchases();
      emit(state.copyWith(
        status: SubscriptionStatus.success,
        isPremium: restored,
        purchaseSucceeded: restored,
        errorMessage: restored ? null : 'Không tìm thấy giao dịch trước đó.',
      ));
      return restored;
    } on SubscriptionException catch (e) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: e.message,
      ));
      return false;
    } catch (_) {
      emit(state.copyWith(
        status: SubscriptionStatus.error,
        errorMessage: 'Không thể khôi phục giao dịch.',
      ));
      return false;
    }
  }

  void acknowledgeSuccess() {
    emit(state.copyWith(
      status: SubscriptionStatus.idle,
      clearPurchaseSuccess: true,
      clearError: true,
    ));
  }

  @override
  Future<void> close() {
    _premiumSub?.cancel();
    return super.close();
  }
}
