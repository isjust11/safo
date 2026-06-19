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
    return Column(
      children: [
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.accent, width: 1.5),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: isLoading ? null : onPressed,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: isLoading
                  ? const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    )
                  : const Icon(
                      Icons.fingerprint,
                      size: 40,
                      color: AppColors.accent,
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Mở khóa bằng sinh trắc học',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }
}
