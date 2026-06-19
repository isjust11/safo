import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/core/config/app_env.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/features/preferences/cubit/app_preferences_cubit.dart';
import 'package:safo/features/settings/cubit/settings_cubit.dart';
import 'package:safo/features/settings/cubit/settings_state.dart';
import 'package:safo/features/subscription/cubit/subscription_cubit.dart';
import 'package:safo/features/vault/cubit/vault_cubit.dart';
import 'package:safo/l10n/app_localizations.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';
import 'package:url_launcher/url_launcher.dart';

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
    context.read<SubscriptionCubit>().stream.listen((subState) {
      if (mounted) {
        context.read<SettingsCubit>().refreshPremiumStatus(subState.isPremium);
      }
    });
  }

  String _getThemeName(BuildContext context, ThemeMode mode) {
    final l10n = AppLocalizations.of(context);
    switch (mode) {
      case ThemeMode.light:
        return l10n.themeLight;
      case ThemeMode.dark:
        return l10n.themeDark;
      case ThemeMode.system:
        return l10n.themeSystem;
    }
  }

  String _getLanguageName(BuildContext context, Locale? locale) {
    final l10n = AppLocalizations.of(context);
    if (locale == null) return l10n.languageSystem;
    if (locale.languageCode == 'vi') return l10n.languageVietnamese;
    if (locale.languageCode == 'en') return l10n.languageEnglish;
    return locale.languageCode;
  }

  void _showThemeSelector(BuildContext context) {
    final cubit = context.read<AppPreferencesCubit>();
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.theme),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ThemeMode.values.map((mode) {
            return RadioListTile<ThemeMode>(
              title: Text(_getThemeName(context, mode)),
              value: mode,
              groupValue: cubit.state.themeMode,
              onChanged: (val) {
                if (val != null) {
                  cubit.setThemeMode(val);
                  Navigator.pop(ctx);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showLanguageSelector(BuildContext context) {
    final cubit = context.read<AppPreferencesCubit>();
    final l10n = AppLocalizations.of(context);
    final options = [
      (label: l10n.languageSystem, value: null as Locale?),
      (label: l10n.languageVietnamese, value: const Locale('vi')),
      (label: l10n.languageEnglish, value: const Locale('en')),
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.language),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((opt) {
            return RadioListTile<Locale?>(
              title: Text(opt.label),
              value: opt.value,
              groupValue: cubit.state.locale,
              onChanged: (val) {
                cubit.setLocale(val);
                Navigator.pop(ctx);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showDebugInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.appEnvDebug),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: AppEnv.debugSummary.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        e.value,
                        style: const TextStyle(color: AppColors.textSecondary),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final prefsCubit = context.watch<AppPreferencesCubit>();
    final prefsState = prefsCubit.state;

    return SafeFolioScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.settings),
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
              if (state.isPremium)
                const _PremiumBadge()
              else
                _UpgradeCard(onTap: () => context.push('/paywall')),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(label: l10n.security),
              _SettingsCard(
                children: [
                  _ActionTile(
                    icon: Icons.lock_reset_outlined,
                    title: l10n.changePin,
                    onTap: () => _showChangePinDialog(context),
                  ),
                  const Divider(),
                  _AutoLockSlider(state: state),
                  const Divider(),
                  _InfoTile(
                    icon: Icons.fingerprint,
                    title: l10n.biometricAuth,
                    subtitle: state.biometricAvailable
                        ? l10n.biometricAvailable
                        : l10n.biometricUnavailable,
                    trailing: Switch(
                      value: state.biometricEnabled,
                      onChanged: state.biometricAvailable
                          ? (v) => context
                              .read<SettingsCubit>()
                              .setBiometricEnabled(v)
                          : null,
                      activeThumbColor: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(label: l10n.data),
              _SettingsCard(
                children: [
                  _ActionTile(
                    icon: Icons.cloud_upload_outlined,
                    title: l10n.cloudBackup,
                    subtitle: state.isPremium ? null : l10n.premiumRequired,
                    onTap: () {
                      if (state.isPremium) {
                        context.push('/settings/backup');
                      } else {
                        context.push('/paywall');
                      }
                    },
                  ),
                  if (state.isPremium) ...[
                    const Divider(),
                    _InfoTile(
                      icon: Icons.schedule_outlined,
                      title: l10n.autoBackup,
                      subtitle: l10n.autoBackupDesc,
                      trailing: Switch(
                        value: state.autoBackupEnabled,
                        onChanged: (v) async {
                          final ok = await context
                              .read<SettingsCubit>()
                              .setAutoBackupEnabled(v);
                          if (!ok && context.mounted) {
                            context.push('/paywall');
                          }
                        },
                        activeThumbColor: AppColors.accent,
                      ),
                    ),
                  ],
                  const Divider(),
                  _ActionTile(
                    icon: Icons.delete_forever_outlined,
                    title: l10n.wipeAllData,
                    titleColor: AppColors.danger,
                    onTap: () => _confirmWipeAll(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _SectionHeader(label: l10n.info),
              _SettingsCard(
                children: [
                  _ActionTile(
                    icon: Icons.language_outlined,
                    title: l10n.language,
                    subtitle: _getLanguageName(context, prefsState.locale),
                    onTap: () => _showLanguageSelector(context),
                  ),
                  const Divider(),
                  _ActionTile(
                    icon: Icons.palette_outlined,
                    title: l10n.theme,
                    subtitle: _getThemeName(context, prefsState.themeMode),
                    onTap: () => _showThemeSelector(context),
                  ),
                  const Divider(),
                  _ActionTile(
                    icon: Icons.privacy_tip_outlined,
                    title: l10n.privacyPolicy,
                    onTap: () => launchUrl(
                      Uri.parse(AppConstants.privacyPolicyUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  const Divider(),
                  _ActionTile(
                    icon: Icons.info_outline,
                    title: l10n.version,
                    subtitle: AppEnv.appVersion,
                    onTap: () => _showDebugInfo(context),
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
    final l10n = AppLocalizations.of(context);
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.changePin),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: InputDecoration(
                counterText: '',
                hintText: l10n.currentPin,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: newCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: InputDecoration(
                counterText: '',
                hintText: l10n.newPin,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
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
                    SnackBar(content: Text(l10n.pinChangedSuccess)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${l10n.error}: $e')),
                  );
                }
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _confirmWipeAll(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          l10n.wipeAllConfirmTitle,
          style: const TextStyle(color: AppColors.danger),
        ),
        content: Text(
          l10n.wipeAllConfirmDesc,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmWipeAll2(context);
            },
            child: Text(
              l10n.wipe,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmWipeAll2(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          l10n.finalConfirm,
          style: const TextStyle(color: AppColors.danger),
        ),
        content: Text(
          l10n.finalConfirmDesc,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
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
            child: Text(l10n.wipeAll),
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
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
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
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            )
          : null,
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
    final l10n = AppLocalizations.of(context);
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
              Text(l10n.autoLock),
              const Spacer(),
              Text(
                _formatDuration(context, seconds),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('30s', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              Text('5 ${l10n.minutes}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(BuildContext context, int seconds) {
    final l10n = AppLocalizations.of(context);
    if (seconds < 60) return '$seconds ${l10n.seconds}';
    final min = seconds ~/ 60;
    final sec = seconds % 60;
    if (sec == 0) return '$min ${l10n.minutes}';
    return '$min ${l10n.minutes} $sec ${l10n.seconds}';
  }
}

class _PremiumBadge extends StatelessWidget {
  const _PremiumBadge();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accentGold.withValues(alpha: 0.25),
            AppColors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium, color: AppColors.accentGold),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.premiumBadge,
            style: const TextStyle(
              color: AppColors.accentGold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  const _UpgradeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_open_rounded, color: AppColors.accentGold),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.upgradePremium,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    l10n.premiumDesc,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
