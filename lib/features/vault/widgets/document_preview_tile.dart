import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:safo/domain/entities/document_content_type.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

/// Hiển thị preview ảnh hoặc placeholder PDF.
class DocumentPreviewTile extends StatelessWidget {
  const DocumentPreviewTile({
    super.key,
    required this.bytes,
    this.contentType,
    this.height = 140,
    this.fit = BoxFit.cover,
  });

  final Uint8List bytes;
  final DocumentContentType? contentType;
  final double height;
  final BoxFit fit;

  DocumentContentType get _resolvedType {
    if (contentType != null) return contentType!;
    return isPdfBytes(bytes) ? DocumentContentType.pdf : DocumentContentType.image;
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedType == DocumentContentType.pdf) {
      return _PdfPlaceholder(height: height);
    }
    return Image.memory(
      bytes,
      height: height == double.infinity ? null : height,
      width: double.infinity,
      fit: fit,
    );
  }
}

class _PdfPlaceholder extends StatelessWidget {
  const _PdfPlaceholder({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.picture_as_pdf, color: AppColors.danger, size: 40),
          SizedBox(height: AppSpacing.xs),
          Text('PDF', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}
