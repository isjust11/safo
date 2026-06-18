import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/features/scan/cubit/scan_cubit.dart';
import 'package:safo/features/scan/cubit/scan_state.dart';
import 'package:safo/features/scan/domain/capture_mode.dart';
import 'package:safo/features/vault/widgets/document_preview_tile.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

class ScanPreviewScreen extends StatefulWidget {
  const ScanPreviewScreen({super.key});

  @override
  State<ScanPreviewScreen> createState() => _ScanPreviewScreenState();
}

class _ScanPreviewScreenState extends State<ScanPreviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<ScanCubit>();
      if (cubit.state.documentType == null) {
        context.go(cubit.state.captureMode == CaptureMode.import
            ? '/import/type'
            : '/scan/type');
        return;
      }
      if (cubit.state.frontBytes == null) {
        cubit.startCaptureFront();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScanCubit, ScanState>(
      listenWhen: (prev, curr) => curr.step != prev.step,
      listener: (context, state) {
        if (state.step == ScanStep.idle) {
          if (context.canPop()) context.pop();
        }
        if (state.step == ScanStep.done) {
          context.go('/vault');
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            title: Text(_appBarTitle(state)),
          ),
          body: _buildBody(context, state),
        );
      },
    );
  }

  String _appBarTitle(ScanState state) {
    final isImport = state.captureMode == CaptureMode.import;
    final verb = isImport ? 'Import' : 'Quét';
    if (state.step == ScanStep.scanningBack ||
        (state.step == ScanStep.scanning &&
            state.activeSide == DocumentSide.back)) {
      return '$verb mặt sau';
    }
    if (state.step == ScanStep.previewBoth) return 'Xem trước';
    if (state.step == ScanStep.previewFront) return 'Mặt trước';
    return '$verb mặt trước';
  }

  Widget _buildBody(BuildContext context, ScanState state) {
    switch (state.step) {
      case ScanStep.scanning:
      case ScanStep.scanningBack:
        return _ScanningIndicator(
          side: state.activeSide ?? DocumentSide.front,
          isImport: state.captureMode == CaptureMode.import,
        );
      case ScanStep.previewFront:
        return _FrontPreviewView(state: state);
      case ScanStep.previewBoth:
        return _BothSidesPreviewView(state: state);
      case ScanStep.saving:
        return const _SavingIndicator();
      case ScanStep.error:
        return _ErrorView(message: state.errorMessage ?? 'Đã xảy ra lỗi');
      default:
        return const _ScanningIndicator(
          side: DocumentSide.front,
          isImport: false,
        );
    }
  }
}

class _ScanningIndicator extends StatelessWidget {
  const _ScanningIndicator({required this.side, required this.isImport});

  final DocumentSide side;
  final bool isImport;

  @override
  Widget build(BuildContext context) {
    final verb = isImport ? 'import' : 'quét';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.accent),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Đang $verb ${side.labelVi.toLowerCase()}...',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isImport ? 'Chọn file từ thiết bị' : side.scanHintVi,
            style: const TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SavingIndicator extends StatelessWidget {
  const _SavingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.accent),
          SizedBox(height: AppSpacing.lg),
          Text('Đang mã hóa...', style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _FrontPreviewView extends StatelessWidget {
  const _FrontPreviewView({required this.state});

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SideBadge(label: DocumentSide.front.labelVi),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              child: SizedBox.expand(
              child: DocumentPreviewTile(
                bytes: state.frontBytes!,
                fit: BoxFit.contain,
              ),
            ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          child: state.requiresTwoSides
              ? Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            context.read<ScanCubit>().startCaptureBack(),
                        icon: const Icon(Icons.flip_to_back),
                        label: Text(state.captureMode == CaptureMode.import
                            ? 'Import mặt sau'
                            : 'Tiếp tục quét mặt sau'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: () => context
                            .read<ScanCubit>()
                            .retakeSide(DocumentSide.front),
                        icon: const Icon(Icons.replay),
                        label: Text(state.captureMode == CaptureMode.import
                            ? 'Chọn lại mặt trước'
                            : 'Quét lại mặt trước'),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: () => context
                            .read<ScanCubit>()
                            .retakeSide(DocumentSide.front),
                        icon: const Icon(Icons.replay),
                        label: Text(state.captureMode == CaptureMode.import
                            ? 'Chọn lại'
                            : 'Quét lại'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => context.push('/scan/save'),
                        icon: const Icon(Icons.check),
                        label: const Text('Tiếp tục'),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _BothSidesPreviewView extends StatelessWidget {
  const _BothSidesPreviewView({required this.state});

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: _SidePreviewTile(
                    label: DocumentSide.front.labelVi,
                    bytes: state.frontBytes!,
                    isImport: state.captureMode == CaptureMode.import,
                    onRetake: () => context
                        .read<ScanCubit>()
                        .retakeSide(DocumentSide.front),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SidePreviewTile(
                    label: DocumentSide.back.labelVi,
                    bytes: state.backBytes!,
                    isImport: state.captureMode == CaptureMode.import,
                    onRetake: () => context
                        .read<ScanCubit>()
                        .retakeSide(DocumentSide.back),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/scan/save'),
              icon: const Icon(Icons.check),
              label: const Text('Tiếp tục lưu'),
            ),
          ),
        ),
      ],
    );
  }
}

class _SidePreviewTile extends StatelessWidget {
  const _SidePreviewTile({
    required this.label,
    required this.bytes,
    required this.isImport,
    required this.onRetake,
  });

  final String label;
  final Uint8List bytes;
  final bool isImport;
  final VoidCallback onRetake;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SideBadge(label: label),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            child: SizedBox.expand(
              child: DocumentPreviewTile(bytes: bytes, fit: BoxFit.contain),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: onRetake,
          icon: const Icon(Icons.replay, size: 16, color: Colors.white54),
          label: Text(
            isImport ? 'Chọn lại' : 'Quét lại',
            style: const TextStyle(color: Colors.white54),
          ),
        ),
      ],
    );
  }
}

class _SideBadge extends StatelessWidget {
  const _SideBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.accent,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.danger, size: 56),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Không thể quét',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: const TextStyle(color: Colors.white54),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: () {
                final cubit = context.read<ScanCubit>();
                if (cubit.state.frontBytes == null) {
                  cubit.startCaptureFront();
                } else if (cubit.state.requiresTwoSides &&
                    cubit.state.backBytes == null) {
                  cubit.startCaptureBack();
                } else {
                  cubit.startCaptureFront();
                }
              },
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
