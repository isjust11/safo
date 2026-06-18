import 'package:equatable/equatable.dart';
import 'package:safo/core/constants/app_constants.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.autoLockSeconds = AppConstants.defaultAutoLockSeconds,
    this.biometricEnabled = false,
    this.isLoading = false,
  });

  final int autoLockSeconds;
  final bool biometricEnabled;
  final bool isLoading;

  SettingsState copyWith({
    int? autoLockSeconds,
    bool? biometricEnabled,
    bool? isLoading,
  }) {
    return SettingsState(
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [autoLockSeconds, biometricEnabled, isLoading];
}
