import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/features/backup/cubit/backup_state.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';
import 'package:safo/features/backup/domain/backup_repository.dart';
import 'package:safo/features/backup/domain/cloud_storage_provider.dart';
import 'package:safo/domain/exceptions/premium_required_exception.dart';

class BackupCubit extends Cubit<BackupState> {
  BackupCubit(this._repository) : super(const BackupState());

  final BackupRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final results = await Future.wait<Object?>([
        _repository.getLastBackupAt(),
        _repository.listCloudBackups(),
        _repository.getCloudAccountLabel(),
        _repository.isCloudAvailable(),
      ]);

      emit(
        state.copyWith(
          isLoading: false,
          lastBackupAt: results[0] as DateTime?,
          cloudBackups: results[1]! as List<BackupMetadata>,
          accountLabel: results[2] as String?,
          cloudAvailable: results[3]! as bool,
          status: BackupStatus.idle,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  Future<void> backupNow() async {
    emit(
      state.copyWith(
        status: BackupStatus.backingUp,
        progress: 0,
        clearError: true,
        clearBiometricPrompt: true,
      ),
    );

    try {
      await _repository.backupNow(
        onProgress: (p) => emit(state.copyWith(progress: p)),
      );
      final lastAt = await _repository.getLastBackupAt();
      final backups = await _repository.listCloudBackups();
      emit(
        state.copyWith(
          status: BackupStatus.success,
          progress: 1,
          lastBackupAt: lastAt,
          cloudBackups: backups,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: BackupStatus.error,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  Future<bool> restoreLatest(String pin) async {
    emit(
      state.copyWith(
        status: BackupStatus.restoring,
        progress: 0,
        clearError: true,
      ),
    );

    try {
      await _repository.restoreLatest(
        pin: pin,
        onProgress: (p) => emit(state.copyWith(progress: p)),
      );
      final lastAt = await _repository.getLastBackupAt();
      emit(
        state.copyWith(
          status: BackupStatus.success,
          progress: 1,
          lastBackupAt: lastAt,
          needsBiometricSetup: true,
        ),
      );
      return true;
    } catch (e) {
      emit(
        state.copyWith(
          status: BackupStatus.error,
          errorMessage: _friendlyError(e),
        ),
      );
      return false;
    }
  }

  void acknowledgeSuccess() {
    emit(
      state.copyWith(
        status: BackupStatus.idle,
        clearError: true,
      ),
    );
  }

  void dismissBiometricPrompt() {
    emit(state.copyWith(clearBiometricPrompt: true));
  }

  String _friendlyError(Object e) {
    if (e is CloudStorageException) return e.message;
    if (e is FormatException) return e.message;
    if (e is PremiumRequiredException) {
      return 'Tính năng này cần Safe Folio Premium.';
    }
    if (e is StateError) return e.message;
    return 'Không thể hoàn tất thao tác sao lưu.';
  }
}
