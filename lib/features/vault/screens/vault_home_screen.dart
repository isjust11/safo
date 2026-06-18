import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/features/vault/cubit/vault_state.dart';
import 'package:safo/features/vault/widgets/document_card_factory.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';

class VaultHomeScreen extends StatefulWidget {
  const VaultHomeScreen({super.key});

  @override
  State<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends State<VaultHomeScreen> {
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    context.read<VaultCubit>().watchDocuments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeFolioScaffold(
      appBar: _buildAppBar(context),
      floatingActionButton: _buildFab(context),
      body: Column(
        children: [
          SizedBox(height: kToolbarHeight + MediaQuery.of(context).padding.top),
          if (_showSearch) _SearchBar(controller: _searchController),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Safe Folio',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            'Vault của bạn',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            _showSearch ? Icons.search_off : Icons.search,
            color: AppColors.textSecondary,
          ),
          onPressed: () {
            setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) {
                _searchController.clear();
                context.read<VaultCubit>().search('');
              }
            });
          },
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined, color: AppColors.textSecondary),
          onPressed: () => context.push('/settings'),
        ),
        IconButton(
          icon: const Icon(Icons.lock_outline, color: AppColors.textSecondary),
          onPressed: () {
            context.read<VaultCubit>().clearCache();
            context.read<AuthCubit>().lock();
            context.go('/unlock');
          },
        ),
      ],
    );
  }

  Widget _buildFab(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _showAddDocumentSheet(context),
      icon: const Icon(Icons.add),
      label: const Text('Thêm tài liệu'),
    );
  }

  void _showAddDocumentSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              leading: const Icon(Icons.document_scanner_outlined,
                  color: AppColors.accent),
              title: const Text('Quét tài liệu'),
              subtitle: const Text(
                'Dùng camera, tự căn chỉnh góc',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/scan/type');
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_upload_outlined,
                  color: AppColors.accent),
              title: const Text('Import từ file'),
              subtitle: const Text(
                'Ảnh JPG/PNG hoặc PDF từ thiết bị',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/import/type');
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return BlocBuilder<VaultCubit, VaultState>(
      builder: (context, state) {
        if (state is VaultLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          );
        }
        if (state is VaultError) {
          return Center(
            child: Text(
              'Lỗi: ${state.message}',
              style: const TextStyle(color: AppColors.danger),
            ),
          );
        }
        if (state is VaultData) {
          final docs = state.filtered;
          if (docs.isEmpty) {
            return _EmptyState(hasQuery: state.query.isNotEmpty);
          }
          return _DocumentGrid(state: state);
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.sm,
        AppSpacing.screenPadding,
        0,
      ),
      child: TextField(
        controller: controller,
        autofocus: true,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: const InputDecoration(
          hintText: 'Tìm tài liệu...',
          prefixIcon: Icon(Icons.search, color: AppColors.textSecondary),
        ),
        onChanged: (q) => context.read<VaultCubit>().search(q),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasQuery});

  final bool hasQuery;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasQuery ? Icons.search_off : Icons.shield_outlined,
              size: 72,
              color: AppColors.textSecondary.withValues(alpha: 0.4),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              hasQuery ? 'Không tìm thấy tài liệu' : 'Vault đang trống',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              hasQuery
                  ? 'Thử từ khóa khác'
                  : 'Nhấn nút Quét bên dưới để lưu\ngiấy tờ đầu tiên của bạn',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentGrid extends StatelessWidget {
  const _DocumentGrid({required this.state});

  final VaultData state;

  @override
  Widget build(BuildContext context) {
    final docs = state.filtered;
    final crossAxisCount =
        MediaQuery.of(context).size.width > 600 ? 3 : 2;

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () async => context.read<VaultCubit>().watchDocuments(),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.md,
          AppSpacing.screenPadding,
          100, // FAB clearance
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: AppSpacing.gridSpacing,
          mainAxisSpacing: AppSpacing.gridSpacing,
          childAspectRatio: 1.586,
        ),
        itemCount: docs.length,
        itemBuilder: (context, index) {
          final doc = docs[index];
          // trigger lazy thumb load
          context.read<VaultCubit>().loadThumb(doc.uuid);
          final thumb = state.thumbCache[doc.uuid];

          return DocumentCardFactory(
            document: doc,
            thumbBytes: thumb,
            onTap: () => context.push('/vault/${doc.uuid}'),
            onLongPress: () => _showContextMenu(context, doc.uuid, doc.title),
          );
        },
      ),
    );
  }

  void _showContextMenu(BuildContext context, String uuid, String title) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ContextMenu(
        uuid: uuid,
        title: title,
        vaultCubit: context.read<VaultCubit>(),
      ),
    );
  }
}

class _ContextMenu extends StatelessWidget {
  const _ContextMenu({
    required this.uuid,
    required this.title,
    required this.vaultCubit,
  });

  final String uuid;
  final String title;
  final VaultCubit vaultCubit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: AppColors.textPrimary),
            title: const Text('Đổi tên'),
            onTap: () {
              Navigator.pop(context);
              _showRenameDialog(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.danger),
            title: const Text('Xóa', style: TextStyle(color: AppColors.danger)),
            onTap: () {
              Navigator.pop(context);
              _confirmDelete(context);
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }

  void _showRenameDialog(BuildContext context) {
    final ctrl = TextEditingController(text: title);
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
              if (name.isNotEmpty) vaultCubit.renameDocument(uuid, name);
              Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xóa tài liệu?'),
        content: Text(
          'Tài liệu "$title" sẽ bị xóa vĩnh viễn.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              vaultCubit.deleteDocument(uuid);
              Navigator.pop(ctx);
            },
            child: const Text('Xóa', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}
