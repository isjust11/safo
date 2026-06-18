import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/settings/cubit/settings_cubit.dart';
import 'package:safo/features/settings/cubit/settings_state.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SettingsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return SafeFolioScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Cài đặt'),
      ),
      body: BlocBuilder<SettingsCubit, SettingsState>(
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
              _SectionHeader(label: 'Bảo mật'),
              _SettingsCard(
                children: [
                  _ActionTile(
                    icon: Icons.lock_reset_outlined,
                    title: 'Đổi PIN',
                    onTap: () => _showChangePinDialog(context),
                  ),
                  const Divider(),
                  _AutoLockSlider(state: state),
                  const Divider(),
                  _InfoTile(
                    icon: Icons.fingerprint,
                    title: 'Sinh trắc học',
                    subtitle: 'Sắp có — Phase 4',
                    trailing: Switch(
                      value: false,
                      onChanged: null,
                      activeThumbColor: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(label: 'Dữ liệu'),
              _SettingsCard(
                children: [
                  _InfoTile(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Sao lưu đám mây',
                    subtitle: 'Sắp có — Phase 3',
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Divider(),
                  _ActionTile(
                    icon: Icons.delete_forever_outlined,
                    title: 'Xóa toàn bộ dữ liệu',
                    titleColor: AppColors.danger,
                    onTap: () => _confirmWipeAll(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(label: 'Thông tin'),
              _SettingsCard(
                children: [
                  _InfoTile(
                    icon: Icons.info_outline,
                    title: 'Phiên bản',
                    subtitle: '1.0.0',
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _showChangePinDialog(BuildContext context) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Đổi PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                counterText: '',
                hintText: 'PIN hiện tại',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: newCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                counterText: '',
                hintText: 'PIN mới (4 chữ số)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context
                    .read<AuthCubit>()
                    .changePin(oldCtrl.text, newCtrl.text);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã đổi PIN thành công')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e')),
                  );
                }
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _confirmWipeAll(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Xóa toàn bộ?',
          style: TextStyle(color: AppColors.danger),
        ),
        content: const Text(
          'Tất cả tài liệu và PIN sẽ bị xóa vĩnh viễn.\n'
          'Không thể khôi phục nếu không có bản sao lưu.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmWipeAll2(context);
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

  void _confirmWipeAll2(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Xác nhận lần cuối',
          style: TextStyle(color: AppColors.danger),
        ),
        content: const Text(
          'Nhấn "Xóa tất cả" để hoàn tất. Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              context.read<VaultCubit>().clearCache();
              await context.read<AuthCubit>().wipeAll();
              if (context.mounted) context.go('/');
            },
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: AppSpacing.sm,
        left: AppSpacing.xs,
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.accent,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: children,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: titleColor ?? AppColors.textPrimary),
      title: Text(
        title,
        style: TextStyle(color: titleColor ?? AppColors.textPrimary),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(title),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            )
          : null,
      trailing: trailing,
    );
  }
}

class _AutoLockSlider extends StatelessWidget {
  const _AutoLockSlider({required this.state});

  final SettingsState state;

  @override
  Widget build(BuildContext context) {
    final seconds = state.autoLockSeconds;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, color: AppColors.textSecondary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              const Text('Tự khóa sau'),
              const Spacer(),
              Text(
                _formatDuration(seconds),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Slider(
            value: seconds.toDouble(),
            min: 30,
            max: 300,
            divisions: 9,
            onChanged: (v) =>
                context.read<SettingsCubit>().setAutoLockSeconds(v.round()),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('30s', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              Text('5 phút', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    if (seconds < 60) return '$seconds giây';
    final min = seconds ~/ 60;
    final sec = seconds % 60;
    return sec == 0 ? '$min phút' : '$min phút $sec giây';
  }
}
