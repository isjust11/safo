import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

/// Credit-card ratio 1.586:1 (85.6mm × 53.98mm standard ID)
class CccdCard extends StatelessWidget {
  const CccdCard({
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
              _Background(thumbBytes: thumbBytes),
              _Overlay(),
              _Content(title: title),
            ],
          ),
        ),
      ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background({this.thumbBytes});

  final Uint8List? thumbBytes;

  @override
  Widget build(BuildContext context) {
    if (thumbBytes != null) {
      return Image.memory(
        thumbBytes!,
        fit: BoxFit.cover,
        errorBuilder: (ctx, e, s) => _GradientFallback(),
      );
    }
    return _GradientFallback();
  }
}

class _GradientFallback extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A2A3A),
            Color(0xFF0A1520),
          ],
        ),
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 0, sigmaY: 0),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.1),
              Colors.black.withValues(alpha: 0.55),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_outlined, color: AppColors.accent, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'CCCD',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.accent,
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
          const SizedBox(height: 4),
          Text(
            '*** *** ****',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 2,
                ),
          ),
        ],
      ),
    );
  }
}
