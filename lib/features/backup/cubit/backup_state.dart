import 'package:equatable/equatable.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';

enum BackupStatus { idle, backingUp, restoring, success, error }

class BackupState extends Equatable {
  const BackupState({
    this.status = BackupStatus.idle,
    this.isLoading = false,
    this.progress = 0,
    this.lastBackupAt,
    this.cloudBackups = const [],
    this.accountLabel,
    this.cloudAvailable = false,
    this.errorMessage,
    this.needsBiometricSetup = false,
  });

  final BackupStatus status;
  final bool isLoading;
  final double progress;
  final DateTime? lastBackupAt;
  final List<BackupMetadata> cloudBackups;
  final String? accountLabel;
  final bool cloudAvailable;
  final String? errorMessage;
  final bool needsBiometricSetup;

  bool get isBusy =>
      status == BackupStatus.backingUp || status == BackupStatus.restoring;

  BackupState copyWith({
    BackupStatus? status,
    bool? isLoading,
    double? progress,
    DateTime? lastBackupAt,
    List<BackupMetadata>? cloudBackups,
    String? accountLabel,
    bool? cloudAvailable,
    String? errorMessage,
    bool? needsBiometricSetup,
    bool clearError = false,
    bool clearBiometricPrompt = false,
  }) {
    return BackupState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      progress: progress ?? this.progress,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      cloudBackups: cloudBackups ?? this.cloudBackups,
      accountLabel: accountLabel ?? this.accountLabel,
      cloudAvailable: cloudAvailable ?? this.cloudAvailable,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      needsBiometricSetup: clearBiometricPrompt
          ? false
          : (needsBiometricSetup ?? this.needsBiometricSetup),
    );
  }

  @override
  List<Object?> get props => [
        status,
        isLoading,
        progress,
        lastBackupAt,
        cloudBackups,
        accountLabel,
        cloudAvailable,
        errorMessage,
        needsBiometricSetup,
      ];
}
