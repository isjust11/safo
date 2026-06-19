import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/core/subscription/feature_gate_service.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';

class _MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  group('FeatureGateService', () {
    late _MockSubscriptionRepository repo;
    late FeatureGateService gate;

    setUp(() {
      repo = _MockSubscriptionRepository();
      when(() => repo.isStoreConfigured).thenReturn(false);
      gate = FeatureGateService(repo);
    });

    test('free user can add when under limit', () async {
      when(() => repo.isPremium()).thenAnswer((_) async => false);
      expect(await gate.canAddDocument(0), isTrue);
      expect(await gate.canAddDocument(2), isTrue);
    });

    test('free user blocked at limit', () async {
      when(() => repo.isPremium()).thenAnswer((_) async => false);
      expect(
        await gate.canAddDocument(AppConstants.freeDocumentLimit),
        isFalse,
      );
    });

    test('premium user unlimited documents', () async {
      when(() => repo.isPremium()).thenAnswer((_) async => true);
      expect(await gate.canAddDocument(100), isTrue);
    });

    test('cloud backup requires premium', () async {
      when(() => repo.isPremium()).thenAnswer((_) async => false);
      expect(await gate.canUseCloudBackup(), isFalse);

      when(() => repo.isPremium()).thenAnswer((_) async => true);
      expect(await gate.canUseCloudBackup(), isTrue);
    });
  });
}
