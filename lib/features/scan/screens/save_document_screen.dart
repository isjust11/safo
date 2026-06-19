import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/features/scan/cubit/scan_cubit.dart';
import 'package:safo/features/scan/cubit/scan_state.dart';
import 'package:safo/features/vault/widgets/document_preview_tile.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';

class SaveDocumentScreen extends StatefulWidget {
  const SaveDocumentScreen({super.key});

  @override
  State<SaveDocumentScreen> createState() => _SaveDocumentScreenState();
}

class _SaveDocumentScreenState extends State<SaveDocumentScreen> {
  final _titleController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<ScanCubit>().state;
      if (!state.isReadyToSave) {
        context.go('/scan/preview');
        return;
      }
      if (state.suggestedTitle != null && _titleController.text.isEmpty) {
        _titleController.text = state.suggestedTitle!;
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ScanCubit, ScanState>(
      listenWhen: (prev, curr) => curr.step != prev.step,
      listener: (context, state) {
        if (state.step == ScanStep.done) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã lưu tài liệu thành công')),
          );
          context.go('/vault');
        }
        if (state.step == ScanStep.paywallRequired) {
          context.push('/paywall').then((purchased) {
            if (purchased == true && context.mounted) {
              context.read<ScanCubit>().saveDocument(
                    title: _titleController.text.trim(),
                  );
            } else if (context.mounted) {
              context.read<ScanCubit>().resetPaywallGate();
            }
          });
        }
      },
      child: SafeFolioScaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Lưu tài liệu'),
        ),
        body: BlocBuilder<ScanCubit, ScanState>(
          builder: (context, state) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: AppSpacing.screenPadding,
                right: AppSpacing.screenPadding,
                top: kToolbarHeight +
                    MediaQuery.of(context).padding.top +
                    AppSpacing.md,
                bottom: AppSpacing.xl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TypeBadge(typeLabel: state.documentType?.labelVi ?? ''),
                    const SizedBox(height: AppSpacing.md),
                    _SidesPreview(state: state),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Tên tài liệu',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _titleController,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: _hintForType(state),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng nhập tên'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: state.step == ScanStep.saving ? null : _save,
                        child: state.step == ScanStep.saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Lưu & Mã hóa'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _hintForType(ScanState state) {
    return switch (state.documentType) {
      null => 'Tên tài liệu',
      final t when t.requiresTwoSides => 'VD: ${t.labelVi} Nguyễn Văn A',
      final t => 'VD: ${t.labelVi}',
    };
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ScanCubit>().saveDocument(
          title: _titleController.text.trim(),
        );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.typeLabel});

  final String typeLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.label_outline, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          typeLabel,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }
}

class _SidesPreview extends StatelessWidget {
  const _SidesPreview({required this.state});

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final front = state.frontBytes;
    if (front == null) return const SizedBox.shrink();

    if (state.requiresTwoSides && state.backBytes != null) {
      return Row(
        children: [
          Expanded(
            child: _ThumbTile(
              label: DocumentSide.front.labelVi,
              bytes: front,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _ThumbTile(
              label: DocumentSide.back.labelVi,
              bytes: state.backBytes!,
            ),
          ),
        ],
      );
    }

    return Center(
      child: _ThumbTile(label: DocumentSide.front.labelVi, bytes: front),
    );
  }
}

class _ThumbTile extends StatelessWidget {
  const _ThumbTile({required this.label, required this.bytes});

  final String label;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.accent,
              ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: DocumentPreviewTile(bytes: bytes, height: 140),
        ),
      ],
    );
  }
}
