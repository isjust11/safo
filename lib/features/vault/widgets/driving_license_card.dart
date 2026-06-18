import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

class DrivingLicenseCard extends StatelessWidget {
  const DrivingLicenseCard({
    super.key,
    required this.title,
    this.thumbBytes,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final Uint8List? thumbBytes;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.586,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _background(thumbBytes),
              _overlay(),
              _content(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _background(Uint8List? bytes) {
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover,
          errorBuilder: (ctx, e, s) => _gradientFallback());
    }
    return _gradientFallback();
  }

  Widget _gradientFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF0F0F1E)],
        ),
      ),
    );
  }

  Widget _overlay() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.15),
            Colors.black.withValues(alpha: 0.6),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
    );
  }

  Widget _content(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_car_outlined,
                  color: AppColors.accentGold, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'GPLX',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.accentGold,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  shadows: [
                    const Shadow(color: Colors.black54, blurRadius: 4),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}
