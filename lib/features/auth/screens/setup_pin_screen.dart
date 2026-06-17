import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/core/security/auth_state.dart' as core;
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/auth/cubit/auth_state.dart';
import 'package:safo/features/auth/widgets/pin_input_widget.dart';
import 'package:safo/ui/theme/app_colors.dart';

class SetupPinScreen extends StatefulWidget {
  const SetupPinScreen({super.key});

  @override
  State<SetupPinScreen> createState() => _SetupPinScreenState();
}

class _SetupPinScreenState extends State<SetupPinScreen> {
  String? _firstPin;
  bool _confirmStep = false;

  Future<void> _onPinEntered(String pin) async {
    if (!_confirmStep) {
      setState(() {
        _firstPin = pin;
        _confirmStep = true;
      });
      return;
    }

    if (pin != _firstPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PINs do not match. Try again.')),
      );
      setState(() {
        _firstPin = null;
        _confirmStep = false;
      });
      return;
    }

    final cubit = context.read<AuthCubit>();
    final enableBiometric = cubit.state.biometricAvailable;
    if (enableBiometric) {
      final useBio = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Enable biometrics?'),
          content: const Text(
            'Use Face ID or fingerprint for quick unlock. You can still use your PIN on other devices.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Skip')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enable')),
          ],
        ),
      );
      await cubit.setupVault(pin, enableBiometric: useBio == true);
    } else {
      await cubit.setupVault(pin);
    }

    if (!mounted) return;
    if (context.read<AuthCubit>().state.authState == core.AuthState.unlocked) {
      context.go('/vault');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: BlocBuilder<AuthCubit, AuthUiState>(
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 48),
                  Text(
                    _confirmStep ? 'Confirm your PIN' : 'Create a PIN',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your PIN protects cloud backup. Biometrics only unlock on this device.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  PinInputWidget(
                    enabled: !state.isLoading,
                    onCompleted: _onPinEntered,
                  ),
                  const Spacer(),
                  if (state.isLoading) const Center(child: CircularProgressIndicator()),
                  if (state.errorMessage != null)
                    Text(
                      state.errorMessage!,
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
