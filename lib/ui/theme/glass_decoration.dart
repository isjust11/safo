import 'package:flutter/material.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

class GlassDecoration extends Decoration {
  const GlassDecoration({
    this.borderRadius = AppSpacing.cardRadius,
    this.borderOpacity = 0.10,
    this.color = AppColors.surfaceGlass,
  });

  final double borderRadius;
  final double borderOpacity;
  final Color color;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _GlassBoxPainter(
      borderRadius: borderRadius,
      borderOpacity: borderOpacity,
      color: color,
    );
  }
}

class _GlassBoxPainter extends BoxPainter {
  _GlassBoxPainter({
    required this.borderRadius,
    required this.borderOpacity,
    required this.color,
  });

  final double borderRadius;
  final double borderOpacity;
  final Color color;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = offset & (configuration.size ?? Size.zero);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    // Fill
    final fillPaint = Paint()..color = color;
    canvas.drawRRect(rrect, fillPaint);

    // Border
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: borderOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(rrect, borderPaint);
  }
}
