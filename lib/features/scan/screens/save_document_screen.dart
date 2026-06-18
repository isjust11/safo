import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/features/scan/cubit/scan_cubit.dart';
import 'package:safo/features/scan/cubit/scan_state.dart';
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
  DocumentType _selectedType = DocumentType.cccd;

  static const _types = [
    (DocumentType.cccd, 'CCCD / CMND', Icons.badge_outlined),
    (DocumentType.drivingLicense, 'Bằng lái xe', Icons.directions_car_outlined),
    (DocumentType.passport, 'Hộ chiếu', Icons.book_outlined),
    (DocumentType.other, 'Khác', Icons.folder_outlined),
  ];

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
      },
      child: SafeFolioScaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Lưu tài liệu'),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            top: kToolbarHeight + MediaQuery.of(context).padding.top + AppSpacing.md,
            bottom: AppSpacing.xl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PreviewThumbnail(),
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
                  decoration: const InputDecoration(
                    hintText: 'VD: CCCD Nguyễn Văn A',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Loại tài liệu',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                _TypeSelector(
                  types: _types,
                  selected: _selectedType,
                  onChanged: (t) => setState(() => _selectedType = t),
                ),
                const SizedBox(height: AppSpacing.xxl),
                SizedBox(
                  width: double.infinity,
                  child: BlocBuilder<ScanCubit, ScanState>(
                    builder: (context, state) {
                      final saving = state.step == ScanStep.saving;
                      return ElevatedButton(
                        onPressed: saving ? null : _save,
                        child: saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Lưu & Mã hóa'),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ScanCubit>().saveDocument(
          title: _titleController.text.trim(),
          type: _selectedType,
        );
  }
}

class _PreviewThumbnail extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ScanCubit, ScanState>(
      builder: (context, state) {
        if (state.imageBytes == null) return const SizedBox.shrink();
        return Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            child: Image.memory(
              state.imageBytes!,
              height: 180,
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({
    required this.types,
    required this.selected,
    required this.onChanged,
  });

  final List<(DocumentType, String, IconData)> types;
  final DocumentType selected;
  final ValueChanged<DocumentType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: types.map((t) {
        final (type, label, icon) = t;
        final isSelected = selected == type;
        return ChoiceChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: isSelected ? AppColors.accent : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(label),
            ],
          ),
          selected: isSelected,
          onSelected: (_) => onChanged(type),
          selectedColor: AppColors.accent.withValues(alpha: 0.15),
          labelStyle: TextStyle(
            color: isSelected ? AppColors.accent : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        );
      }).toList(),
    );
  }
}
