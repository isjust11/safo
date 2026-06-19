import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:local_auth/local_auth.dart';
import 'package:safo/core/crypto/aes_service.dart';
import 'package:safo/core/crypto/key_hierarchy.dart';
import 'package:safo/core/crypto/pbkdf2_service.dart';
import 'package:safo/core/security/biometric_key_service.dart';
import 'package:safo/core/security/field_encryption_service.dart';
import 'package:safo/core/security/file_encryption_service.dart';
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/core/security/recovery_export_service.dart';
import 'package:safo/core/security/secure_storage_service.dart';
import 'package:safo/data/local/isar_service.dart';
import 'package:safo/data/repositories/document_repository_impl.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/backup/cubit/backup_cubit.dart';
import 'package:safo/features/backup/data/auto_backup_scheduler.dart';
import 'package:safo/features/backup/data/backup_bundle_builder.dart';
import 'package:safo/features/backup/data/backup_bundle_restorer.dart';
import 'package:safo/features/backup/data/backup_repository_impl.dart';
import 'package:safo/features/backup/domain/backup_repository.dart';
import 'package:safo/features/backup/domain/cloud_storage_provider.dart';
import 'package:safo/features/scan/domain/document_scanner_service.dart';
import 'package:safo/features/scan/domain/document_import_service.dart';
import 'package:safo/features/scan/services/fake_document_scanner.dart';
import 'package:safo/features/scan/services/file_picker_import_service.dart';
import 'package:safo/features/scan/services/image_picker_scanner.dart';
import 'package:safo/features/scan/services/ml_kit_document_scanner.dart';
import 'package:safo/features/settings/cubit/settings_cubit.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/features/preferences/data/user_preferences_repository.dart';
import 'package:safo/features/preferences/cubit/app_preferences_cubit.dart';
import 'package:safo/features/subscription/domain/subscription_repository.dart';
import 'package:safo/features/subscription/data/revenue_cat_subscription_repository.dart';
import 'package:safo/core/subscription/feature_gate_service.dart';
import 'package:safo/features/subscription/cubit/subscription_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  // Shared preferences (needed synchronously in router/onboarding)
  final prefs = await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(prefs);

  // Preferences & Subscription core
  getIt.registerLazySingleton<UserPreferencesRepository>(
    () => UserPreferencesRepository(getIt<SharedPreferences>()),
  );

  getIt.registerLazySingleton(
    () => AppPreferencesCubit(getIt<UserPreferencesRepository>()),
  );

  getIt.registerLazySingleton<SubscriptionRepository>(
    () => RevenueCatSubscriptionRepository(getIt<SharedPreferences>()),
  );

  getIt.registerLazySingleton(
    () => FeatureGateService(getIt<SubscriptionRepository>()),
  );

  // Core
  getIt.registerLazySingleton(Pbkdf2Service.new);
  getIt.registerLazySingleton(AesService.new);
  getIt.registerLazySingleton(() => KeyHierarchy(getIt<AesService>()));
  getIt.registerLazySingleton(SecureStorageService.new);
  getIt.registerLazySingleton(() => LocalAuthAdapter(LocalAuthentication()));
  getIt.registerLazySingleton(
    () => BiometricKeyService(
      getIt<SecureStorageService>(),
      getIt<LocalAuthAdapter>(),
    ),
  );
  getIt.registerLazySingleton(IsarService.new);
  getIt.registerLazySingleton(() => FileEncryptionService(getIt<AesService>()));
  getIt.registerLazySingleton(() => FieldEncryptionService(getIt<AesService>()));
  getIt.registerLazySingleton(
    () => RecoveryExportService(getIt<AesService>(), getIt<KeyHierarchy>()),
  );
  getIt.registerLazySingleton(
    () => KeySessionManager(
      secureStorage: getIt<SecureStorageService>(),
      pbkdf2Service: getIt<Pbkdf2Service>(),
      keyHierarchy: getIt<KeyHierarchy>(),
      biometricKeyService: getIt<BiometricKeyService>(),
      isarService: getIt<IsarService>(),
      fileEncryptionService: getIt<FileEncryptionService>(),
      fieldEncryptionService: getIt<FieldEncryptionService>(),
      recoveryExportService: getIt<RecoveryExportService>(),
    ),
  );

  // Data
  getIt.registerLazySingleton<DocumentRepository>(
    () => DocumentRepositoryImpl(
      getIt<IsarService>(),
      getIt<FileEncryptionService>(),
      getIt<FieldEncryptionService>(),
      getIt<FeatureGateService>(),
    ),
  );

  getIt.registerLazySingleton<DocumentImportService>(
    FilePickerImportService.new,
  );

  // Scanner — platform-conditional
  getIt.registerLazySingleton<DocumentScannerService>(() {
    if (Platform.isAndroid) return MlKitDocumentScanner();
    if (Platform.isIOS) return ImagePickerScanner();
    return const FakeDocumentScanner();
  });

  getIt.registerLazySingleton<CloudStorageProvider>(
    CloudStorageProvider.forPlatform,
  );

  getIt.registerLazySingleton(
    () => BackupBundleBuilder(getIt<KeySessionManager>()),
  );

  getIt.registerLazySingleton(
    () => BackupBundleRestorer(
      getIt<KeySessionManager>(),
      getIt<BiometricKeyService>(),
    ),
  );

  getIt.registerLazySingleton<BackupRepository>(
    () => BackupRepositoryImpl(
      keySessionManager: getIt<KeySessionManager>(),
      isarService: getIt<IsarService>(),
      bundleBuilder: getIt<BackupBundleBuilder>(),
      bundleRestorer: getIt<BackupBundleRestorer>(),
      cloudProvider: getIt<CloudStorageProvider>(),
      featureGate: getIt<FeatureGateService>(),
    ),
  );

  getIt.registerLazySingleton(
    () => AutoBackupScheduler(getIt<SharedPreferences>()),
  );

  // Feature cubits (registerFactory so each BlocProvider gets a fresh instance)
  getIt.registerFactory(
    () => AuthCubit(
      getIt<KeySessionManager>(),
      getIt<BiometricKeyService>(),
      getIt<SecureStorageService>(),
    ),
  );

  getIt.registerFactory(
    () => VaultCubit(getIt<DocumentRepository>()),
  );

  getIt.registerFactory(
    () => BackupCubit(getIt<BackupRepository>()),
  );

  getIt.registerFactory(
    () => SubscriptionCubit(getIt<SubscriptionRepository>()),
  );

  getIt.registerFactory(
    () => SettingsCubit(
      getIt<SharedPreferences>(),
      getIt<KeySessionManager>(),
      getIt<SecureStorageService>(),
      getIt<BiometricKeyService>(),
      getIt<SubscriptionRepository>(),
      getIt<FeatureGateService>(),
      getIt<AutoBackupScheduler>(),
    ),
  );
}

Future<void> initializeSubscriptions() async {
  await getIt<SubscriptionRepository>().initialize();
}
