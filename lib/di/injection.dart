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

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  getIt.registerLazySingleton(Pbkdf2Service.new);
  getIt.registerLazySingleton(AesService.new);
  getIt.registerLazySingleton(() => KeyHierarchy(getIt<AesService>()));
  getIt.registerLazySingleton(SecureStorageService.new);
  getIt.registerLazySingleton(() => LocalAuthAdapter(LocalAuthentication()));
  getIt.registerLazySingleton(
    () => BiometricKeyService(getIt<SecureStorageService>(), getIt<LocalAuthAdapter>()),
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
  getIt.registerLazySingleton<DocumentRepository>(
    () => DocumentRepositoryImpl(
      getIt<IsarService>(),
      getIt<FileEncryptionService>(),
      getIt<FieldEncryptionService>(),
    ),
  );
  getIt.registerFactory(
    () => AuthCubit(
      getIt<KeySessionManager>(),
      getIt<BiometricKeyService>(),
      getIt<SecureStorageService>(),
    ),
  );
}
