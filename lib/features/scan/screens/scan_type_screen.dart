import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/features/scan/cubit/scan_cubit.dart';
import 'package:safo/features/scan/domain/capture_mode.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';

class ScanTypeScreen extends StatelessWidget {
  const ScanTypeScreen({super.key, this.captureMode = CaptureMode.scan});

  final CaptureMode captureMode;

  bool get _isImport => captureMode == CaptureMode.import;

  static const _types = [
    (DocumentType.cccd, Icons.badge_outlined, 'CCCD / CMND'),
    (DocumentType.drivingLicense, Icons.directions_car_outlined, 'Bằng lái xe'),
    (DocumentType.passport, Icons.book_outlined, 'Hộ chiếu'),
    (DocumentType.other, Icons.folder_outlined, 'Khác'),
  ];

  String _hintFor(DocumentType type) {
    if (_isImport) {
      return type.requiresTwoSides
          ? 'Import 2 ảnh (mặt trước & sau)'
          : 'Import ảnh hoặc PDF';
    }
    return type.requiresTwoSides
        ? 'Quét mặt trước và mặt sau'
        : 'Quét 1 mặt';
  }

  @override
  Widget build(BuildContext context) {
    return SafeFolioScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(_isImport ? 'Import tài liệu' : 'Chọn loại giấy tờ'),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          left: AppSpacing.screenPadding,
          right: AppSpacing.screenPadding,
          top: kToolbarHeight + MediaQuery.of(context).padding.top + AppSpacing.md,
          bottom: AppSpacing.xl,
        ),
        children: [
          Text(
            _isImport ? 'Import loại giấy tờ nào?' : 'Loại giấy tờ nào bạn muốn quét?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _isImport
                ? 'Chọn file JPG, PNG hoặc PDF từ thiết bị. CCCD/GPLX cần 2 ảnh riêng.'
                : 'CCCD và bằng lái xe cần quét cả hai mặt.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xl),
          ..._types.map((t) {
            final (type, icon, label) = t;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _TypeCard(
                icon: icon,
                label: label,
                hint: _hintFor(type),
                twoSided: type.requiresTwoSides,
                onTap: () {
                  context.read<ScanCubit>().selectType(type, mode: captureMode);
                  context.push('/scan/preview');
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.label,
    required this.hint,
    required this.twoSided,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String hint;
  final bool twoSided;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.accent),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (twoSided)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '2 mặt',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.accentGold,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
