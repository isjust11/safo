import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/auth/cubit/auth_state.dart';
import 'package:safo/features/auth/widgets/biometric_unlock_button.dart';
import 'package:safo/features/auth/widgets/pin_input_widget.dart';
import 'package:safo/l10n/app_localizations.dart';
import 'package:safo/ui/theme/app_colors.dart';

class UnlockPinScreen extends StatefulWidget {
  const UnlockPinScreen({super.key});

  @override
  State<UnlockPinScreen> createState() => _UnlockPinScreenState();
}

class _UnlockPinScreenState extends State<UnlockPinScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    final cubit = context.read<AuthCubit>();
    if (!cubit.state.biometricEnabled) return;
    final success = await cubit.unlockWithBiometric();
    if (success && mounted) {
      context.go('/vault');
    }
  }

  Future<void> _onPinEntered(String pin) async {
    final success = await context.read<AuthCubit>().unlockWithPin(pin);
    if (success && mounted) {
      context.go('/vault');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: BlocBuilder<AuthCubit, AuthUiState>(
            builder: (context, state) {
              final lockout = state.lockoutUntil;
              final lockedOut =
                  lockout != null && DateTime.now().isBefore(lockout);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 48),
                  Text(
                    l10n.unlockVault,
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.enterPinOrBiometric,
                    style: const TextStyle(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  if (state.biometricEnabled)
                    Center(
                      child: BiometricUnlockButton(
                        isLoading: state.isLoading,
                        onPressed: () async {
                          final success =
                              await context.read<AuthCubit>().unlockWithBiometric();
                          if (success && context.mounted) {
                            context.go('/vault');
                          }
                        },
                      ),
                    ),
                  const Spacer(),
                  if (lockedOut)
                    Text(
                      l10n.lockoutMessage(lockout.toLocal().toString().split('.')[0]),
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    )
                  else
                    PinInputWidget(
                      enabled: !state.isLoading,
                      onCompleted: _onPinEntered,
                    ),
                  const Spacer(),
                  if (state.errorMessage != null)
                    Text(
                      state.errorMessage == 'Incorrect PIN'
                          ? l10n.incorrectPin
                          : state.errorMessage!,
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
