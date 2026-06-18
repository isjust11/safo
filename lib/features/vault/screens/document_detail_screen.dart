import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_view/photo_view.dart';
import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_content_type.dart';
import 'package:safo/domain/entities/document_metadata.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/features/vault/widgets/secure_pdf_viewer.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';

class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({super.key, required this.uuid});

  final String uuid;

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen>
    with SingleTickerProviderStateMixin {
  DocumentEntity? _entity;
  Uint8List? _frontBytes;
  Uint8List? _backBytes;
  DocumentContentType _frontContentType = DocumentContentType.image;
  bool _hasBack = false;
  bool _loading = true;
  String? _error;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _loadDocument();
    _enableSecureScreen();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _disableSecureScreen();
    _zeroize(_frontBytes);
    _zeroize(_backBytes);
    super.dispose();
  }

  void _zeroize(Uint8List? bytes) {
    if (bytes == null) return;
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = 0;
    }
  }

  Future<void> _loadDocument() async {
    try {
      final repo = context.read<DocumentRepository>();
      final docs = await repo.getAll();
      final entity = docs.firstWhere(
        (d) => d.uuid == widget.uuid,
        orElse: () => throw StateError('Not found'),
      );
      final front = await repo.decryptFile(widget.uuid);
      final hasBack = await repo.hasBackSide(widget.uuid);
      Uint8List? back;
      if (hasBack) {
        back = await repo.decryptFile(widget.uuid, side: DocumentSide.back);
      }

      final metadata = repo.parseMetadata(entity) ??
          DocumentMetadata.detect(front: front, back: back);

      if (mounted) {
        setState(() {
          _entity = entity;
          _frontBytes = front;
          _backBytes = back;
          _frontContentType = metadata.frontContentType;
          _hasBack = hasBack;
          _loading = false;
        });
        if (hasBack) {
          _tabController = TabController(length: 2, vsync: this);
          setState(() {});
        }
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
        bottom: _hasBack && _tabController != null
            ? TabBar(
                controller: _tabController,
                indicatorColor: AppColors.accent,
                labelColor: AppColors.accent,
                unselectedLabelColor: Colors.white54,
                tabs: const [
                  Tab(text: 'Mặt trước'),
                  Tab(text: 'Mặt sau'),
                ],
              )
            : null,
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
      bottomSheet: _entity != null ? _MetadataSheet(entity: _entity!, hasBack: _hasBack) : null,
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
    if (_frontBytes == null) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    if (_hasBack && _tabController != null && _backBytes != null) {
      return TabBarView(
        controller: _tabController,
        children: [
          _FileViewer(
            bytes: _frontBytes!,
            contentType: _frontContentType,
            heroTag: 'doc_${widget.uuid}_front',
          ),
          _FileViewer(
            bytes: _backBytes!,
            contentType: DocumentContentType.image,
            heroTag: 'doc_${widget.uuid}_back',
          ),
        ],
      );
    }

    return _FileViewer(
      bytes: _frontBytes!,
      contentType: _frontContentType,
      heroTag: 'doc_${widget.uuid}',
    );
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

class _FileViewer extends StatelessWidget {
  const _FileViewer({
    required this.bytes,
    required this.contentType,
    required this.heroTag,
  });

  final Uint8List bytes;
  final DocumentContentType contentType;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: heroTag,
      child: contentType == DocumentContentType.pdf
          ? SecurePdfViewer(bytes: bytes)
          : PhotoView(
              imageProvider: MemoryImage(bytes),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 4,
              backgroundDecoration:
                  const BoxDecoration(color: Colors.black),
              loadingBuilder: (ctx, p) => const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
            ),
    );
  }
}

class _MetadataSheet extends StatelessWidget {
  const _MetadataSheet({required this.entity, required this.hasBack});

  final DocumentEntity entity;
  final bool hasBack;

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
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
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
          _MetaRow(label: 'Loại', value: entity.type.labelVi),
          if (hasBack)
            const _MetaRow(label: 'Số mặt', value: '2 (trước + sau)'),
          _MetaRow(label: 'Ngày tạo', value: _formatDate(entity.createdAt)),
          _MetaRow(label: 'Cập nhật', value: _formatDate(entity.updatedAt)),
        ],
      ),
    );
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
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
