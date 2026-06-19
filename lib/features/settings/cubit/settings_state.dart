import 'package:equatable/equatable.dart';
import 'package:safo/core/constants/app_constants.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.autoLockSeconds = AppConstants.defaultAutoLockSeconds,
    this.biometricEnabled = false,
    this.biometricAvailable = false,
    this.autoBackupEnabled = false,
    this.isPremium = false,
    this.isLoading = false,
  });

  final int autoLockSeconds;
  final bool biometricEnabled;
  final bool biometricAvailable;
  final bool autoBackupEnabled;
  final bool isPremium;
  final bool isLoading;

  SettingsState copyWith({
    int? autoLockSeconds,
    bool? biometricEnabled,
    bool? biometricAvailable,
    bool? autoBackupEnabled,
    bool? isPremium,
    bool? isLoading,
  }) {
    return SettingsState(
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      isPremium: isPremium ?? this.isPremium,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [
        autoLockSeconds,
        biometricEnabled,
        biometricAvailable,
        autoBackupEnabled,
        isPremium,
        isLoading,
      ];
}
