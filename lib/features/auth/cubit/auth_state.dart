import 'package:equatable/equatable.dart';
import 'package:safo/core/security/auth_state.dart';

class AuthUiState extends Equatable {
  const AuthUiState({
    this.authState = AuthState.setupRequired,
    this.isLoading = true,
    this.isInitialized = false,
    this.errorMessage,
    this.biometricAvailable = false,
    this.biometricEnabled = false,
    this.lockoutUntil,
  });

  final AuthState authState;
  final bool isLoading;
  final bool isInitialized;
  final String? errorMessage;
  final bool biometricAvailable;
  final bool biometricEnabled;
  final DateTime? lockoutUntil;

  AuthUiState copyWith({
    AuthState? authState,
    bool? isLoading,
    bool? isInitialized,
    String? errorMessage,
    bool clearError = false,
    bool? biometricAvailable,
    bool? biometricEnabled,
    DateTime? lockoutUntil,
    bool clearLockout = false,
  }) {
    return AuthUiState(
      authState: authState ?? this.authState,
      isLoading: isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      lockoutUntil: clearLockout ? null : (lockoutUntil ?? this.lockoutUntil),
    );
  }

  @override
  List<Object?> get props => [
        authState,
        isLoading,
        isInitialized,
        errorMessage,
        biometricAvailable,
        biometricEnabled,
        lockoutUntil,
      ];
}
