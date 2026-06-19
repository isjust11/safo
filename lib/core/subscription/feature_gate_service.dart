import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';

class FeatureGateService {
  FeatureGateService(this._subscriptionRepository);

  final SubscriptionRepository _subscriptionRepository;

  Future<bool> canAddDocument(int currentCount) async {
    if (await _subscriptionRepository.isPremium()) return true;
    return currentCount < AppConstants.freeDocumentLimit;
  }

  Future<bool> canUseCloudBackup() => _subscriptionRepository.isPremium();

  Future<bool> canAutoBackup() => _subscriptionRepository.isPremium();

  int get freeDocumentLimit => AppConstants.freeDocumentLimit;
}
