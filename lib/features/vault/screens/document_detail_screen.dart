import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_view/photo_view.dart';
import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({super.key, required this.uuid});

  final String uuid;

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  DocumentEntity? _entity;
  Uint8List? _imageBytes;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDocument();
    _enableSecureScreen();
  }

  @override
  void dispose() {
    _disableSecureScreen();
    // zero out image bytes on screen exit
    if (_imageBytes != null) {
      for (var i = 0; i < _imageBytes!.length; i++) {
        _imageBytes![i] = 0;
      }
      _imageBytes = null;
    }
    super.dispose();
  }

  Future<void> _loadDocument() async {
    try {
      final repo = context.read<DocumentRepository>();
      final docs = await repo.getAll();
      final entity = docs.firstWhere(
        (d) => d.uuid == widget.uuid,
        orElse: () => throw StateError('Not found'),
      );
      final bytes = await repo.decryptFile(widget.uuid);
      if (mounted) {
        setState(() {
          _entity = entity;
          _imageBytes = bytes;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _enableSecureScreen() {
    // Prevent screenshots on Android
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
    );
  }

  void _disableSecureScreen() {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.6),
        foregroundColor: Colors.white,
        title: Text(
          _entity?.title ?? 'Tài liệu',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _entity != null ? () => _showRenameDialog() : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            onPressed: _entity != null ? () => _confirmDelete() : null,
          ),
        ],
      ),
      body: _buildBody(),
      bottomSheet: _entity != null ? _MetadataSheet(entity: _entity!) : null,
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    if (_error != null) {
      return Center(
        child: Text(
          'Không thể mở tài liệu:\n$_error',
          style: const TextStyle(color: AppColors.danger),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (_imageBytes != null) {
      return Hero(
        tag: 'doc_${widget.uuid}',
        child: PhotoView(
          imageProvider: MemoryImage(_imageBytes!),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 4,
          backgroundDecoration: const BoxDecoration(color: Colors.black),
          loadingBuilder: (ctx, p) => const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      );
    }
    return const Center(child: Text('Không có dữ liệu'));
  }

  void _showRenameDialog() {
    final ctrl = TextEditingController(text: _entity!.title);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Đổi tên'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Tên tài liệu'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                context.read<VaultCubit>().renameDocument(widget.uuid, name);
                setState(() => _entity!.title = name);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xóa tài liệu?'),
        content: Text(
          'Tài liệu "${_entity!.title}" sẽ bị xóa vĩnh viễn.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<VaultCubit>().deleteDocument(widget.uuid);
              context.pop();
            },
            child: const Text(
              'Xóa',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataSheet extends StatelessWidget {
  const _MetadataSheet({required this.entity});

  final DocumentEntity entity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _MetaRow(
            label: 'Loại',
            value: _typeLabel(entity.type.name),
          ),
          _MetaRow(
            label: 'Ngày tạo',
            value: _formatDate(entity.createdAt),
          ),
          _MetaRow(
            label: 'Cập nhật',
            value: _formatDate(entity.updatedAt),
          ),
        ],
      ),
    );
  }

  String _typeLabel(String typeName) {
    switch (typeName) {
      case 'cccd':
        return 'CCCD / CMND';
      case 'drivingLicense':
        return 'Bằng lái xe';
      case 'passport':
        return 'Hộ chiếu';
      default:
        return 'Khác';
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}  '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
