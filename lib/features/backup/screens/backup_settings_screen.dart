import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/backup/cubit/backup_cubit.dart';
import 'package:safo/features/backup/cubit/backup_state.dart';
import 'package:safo/features/backup/domain/entities/backup_metadata.dart';
import 'package:safo/features/subscription/cubit/subscription_cubit.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';

class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isPremium = context.read<SubscriptionCubit>().state.isPremium;
      if (!isPremium) {
        context.push('/paywall');
        return;
      }
      context.read<BackupCubit>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeFolioScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Sao lưu đám mây'),
      ),
      body: BlocConsumer<BackupCubit, BackupState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status ||
            prev.needsBiometricSetup != curr.needsBiometricSetup,
        listener: (context, state) {
          if (state.status == BackupStatus.success && state.isBusy == false) {
            if (state.needsBiometricSetup) {
              _showBiometricPrompt(context);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sao lưu thành công')),
              );
              context.read<BackupCubit>().acknowledgeSuccess();
            }
          }
          if (state.status == BackupStatus.error && state.errorMessage != null) {
            final msg = state.errorMessage!;
            if (msg.contains('Premium')) {
              context.push('/paywall');
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(msg)),
              );
            }
          }
        },
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }

          return ListView(
            padding: EdgeInsets.only(
              top: kToolbarHeight + MediaQuery.of(context).padding.top + AppSpacing.md,
              left: AppSpacing.screenPadding,
              right: AppSpacing.screenPadding,
              bottom: AppSpacing.xl,
            ),
            children: [
              _WarningBanner(),
              const SizedBox(height: AppSpacing.lg),
              _StatusCard(state: state),
              const SizedBox(height: AppSpacing.lg),
              if (state.isBusy) ...[
                LinearProgressIndicator(
                  value: state.progress > 0 ? state.progress : null,
                  color: AppColors.accent,
                  backgroundColor: AppColors.surface,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  state.status == BackupStatus.backingUp
                      ? 'Đang sao lưu…'
                      : 'Đang khôi phục…',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              _ActionButtons(state: state),
              const SizedBox(height: AppSpacing.lg),
              _HistorySection(backups: state.cloudBackups),
            ],
          );
        },
      ),
    );
  }

  void _showBiometricPrompt(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Khôi phục thành công'),
        content: const Text(
          'Vault đã được khôi phục trên thiết bị này.\n'
          'Bật sinh trắc học để mở khóa nhanh hơn?',
        ),
        actions: [
          TextButton(
            onPressed: () => _finishRestore(context, ctx, enableBiometric: false),
            child: const Text('Bỏ qua'),
          ),
          TextButton(
            onPressed: () => _finishRestore(context, ctx, enableBiometric: true),
            child: const Text('Bật sinh trắc học'),
          ),
        ],
      ),
    );
  }

  Future<void> _finishRestore(
    BuildContext context,
    BuildContext dialogCtx, {
    required bool enableBiometric,
  }) async {
    Navigator.pop(dialogCtx);
    if (enableBiometric) {
      await context.read<AuthCubit>().enableBiometricAfterSetup();
    }
    if (!context.mounted) return;
    context.read<BackupCubit>().dismissBiometricPrompt();
    context.read<VaultCubit>().watchDocuments();
    await context.read<AuthCubit>().initialize();
    if (context.mounted) context.go('/vault');
  }
}

class _WarningBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Mất PIN = không mở được bản sao lưu. '
              'Backup được mã hóa bằng PIN của bạn.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.state});

  final BackupState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trạng thái',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _formatLastBackup(state.lastBackupAt),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (state.accountLabel != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(Icons.account_circle_outlined,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  state.accountLabel!,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ] else if (!state.cloudAvailable) ...[
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Chưa kết nối tài khoản đám mây',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  String _formatLastBackup(DateTime? at) {
    if (at == null) return 'Chưa sao lưu';
    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 1) return 'Vừa sao lưu';
    if (diff.inHours < 1) return 'Đã sao lưu ${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return 'Đã sao lưu ${diff.inHours} giờ trước';
    if (diff.inDays < 7) return 'Đã sao lưu ${diff.inDays} ngày trước';
    return 'Đã sao lưu ${at.day}/${at.month}/${at.year}';
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.state});

  final BackupState state;

  @override
  Widget build(BuildContext context) {
    final disabled = state.isBusy;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: disabled
                ? null
                : () => context.read<BackupCubit>().backupNow(),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Sao lưu ngay'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: disabled
                ? null
                : () => _confirmRestore(context),
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('Khôi phục'),
          ),
        ),
      ],
    );
  }

  void _confirmRestore(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Khôi phục từ đám mây?'),
        content: const Text(
          'Dữ liệu hiện tại sẽ bị thay thế bằng bản sao lưu mới nhất. '
          'Tiếp tục?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _promptPinAndRestore(context);
            },
            child: const Text('Tiếp tục'),
          ),
        ],
      ),
    );
  }

  void _promptPinAndRestore(BuildContext context) {
    final pinCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Nhập PIN'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          decoration: const InputDecoration(
            counterText: '',
            hintText: 'PIN để giải mã backup',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<BackupCubit>().restoreLatest(pinCtrl.text);
            },
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.backups});

  final List<BackupMetadata> backups;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LỊCH SỬ SAO LƯU',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.accent,
                letterSpacing: 1.2,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (backups.isEmpty)
          const Text(
            'Chưa có bản sao lưu trên đám mây',
            style: TextStyle(color: AppColors.textSecondary),
          )
        else
          ...backups.map(
            (b) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insert_drive_file_outlined,
                  color: AppColors.textSecondary),
              title: Text(b.name, style: const TextStyle(fontSize: 13)),
              subtitle: Text(
                '${_formatDate(b.createdAt)} · ${_formatSize(b.size)}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year} ${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
