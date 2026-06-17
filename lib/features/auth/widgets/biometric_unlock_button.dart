import 'package:flutter/material.dart';
import 'package:safo/ui/theme/app_colors.dart';

class BiometricUnlockButton extends StatelessWidget {
  const BiometricUnlockButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: const Icon(Icons.fingerprint, color: AppColors.primary),
      label: const Text('Unlock with biometrics'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onBackground,
        side: const BorderSide(color: AppColors.primary),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    );
  }
}
