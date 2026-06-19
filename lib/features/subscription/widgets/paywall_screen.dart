import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/features/subscription/cubit/subscription_cubit.dart';
import 'package:safo/features/subscription/cubit/subscription_state.dart';
import 'package:safo/l10n/app_localizations.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:safo/ui/widgets/glass_card.dart';
import 'package:safo/ui/widgets/safo_scaffold.dart';
import 'package:url_launcher/url_launcher.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SubscriptionCubit>().initialize();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeFolioScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => context.pop(),
          ),
        ],
      ),
      body: BlocConsumer<SubscriptionCubit, SubscriptionState>(
        listenWhen: (prev, curr) =>
            prev.purchaseSucceeded != curr.purchaseSucceeded ||
            prev.status != curr.status,
        listener: (context, state) {
          if (state.purchaseSucceeded) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.premiumWelcome)),
            );
            context.read<SubscriptionCubit>().acknowledgeSuccess();
            context.pop(true);
          }
          if (state.status == SubscriptionStatus.error &&
              state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }
        },
        builder: (context, state) {
          if (state.status == SubscriptionStatus.loading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accentGold),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.only(
              left: AppSpacing.screenPadding,
              right: AppSpacing.screenPadding,
              bottom: AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 56,
                  color: AppColors.accentGold,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.unlockPremiumTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.unlockPremiumDesc,
                  style: const TextStyle(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                const _ComparisonTable(),
                const SizedBox(height: AppSpacing.lg),
                if (state.useDebugPreview) const _DevPreviewBanner(),
                if (state.useDebugPreview) ...[
                  _PurchaseButton(
                    label:
                        '${l10n.annualPlan} — ${AppConstants.premiumAnnualPricePreview}',
                    subtitle: l10n.previewNoStore,
                    highlighted: true,
                    loading: state.status == SubscriptionStatus.purchasing,
                    onPressed: state.isBusy
                        ? null
                        : () => context.read<SubscriptionCubit>().grantDebugPremium(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _PurchaseButton(
                    label:
                        '${l10n.lifetimePlan} — ${AppConstants.premiumLifetimePricePreview}',
                    subtitle: l10n.previewEnablePremium,
                    onPressed: state.isBusy
                        ? null
                        : () => context.read<SubscriptionCubit>().grantDebugPremium(),
                  ),
                ] else ...[
                  if (state.annualPackage != null)
                    _PurchaseButton(
                      label: '${l10n.annualPlan} — ${_priceLabel(state.annualPackage!)}',
                      subtitle: l10n.bestValue,
                      highlighted: true,
                      loading: state.status == SubscriptionStatus.purchasing,
                      onPressed: state.isBusy
                          ? null
                          : () =>
                                context.read<SubscriptionCubit>().purchaseAnnual(),
                    ),
                  if (state.lifetimePackage != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _PurchaseButton(
                      label:
                          '${l10n.lifetimePlan} — ${_priceLabel(state.lifetimePackage!)}',
                      loading: state.status == SubscriptionStatus.purchasing,
                      onPressed: state.isBusy
                          ? null
                          : () => context
                              .read<SubscriptionCubit>()
                              .purchaseLifetime(),
                    ),
                  ],
                  if (state.annualPackage == null &&
                      state.lifetimePackage == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Text(
                        l10n.loadingPremium,
                        style: const TextStyle(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
                if (kDebugMode && state.isPremium && state.useDebugPreview) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: () =>
                        context.read<SubscriptionCubit>().revokeDebugPremium(),
                    child: Text(
                      l10n.disablePremiumDev,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (state.isStoreConfigured)
                  TextButton(
                    onPressed: state.isBusy
                        ? null
                        : () =>
                            context.read<SubscriptionCubit>().restorePurchases(),
                    child: state.status == SubscriptionStatus.restoring
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.restorePurchases),
                  ),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(AppConstants.privacyPolicyUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(
                    l10n.privacyPolicy,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _priceLabel(Package package) {
    return package.storeProduct.priceString;
  }
}

class _DevPreviewBanner extends StatelessWidget {
  const _DevPreviewBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.3)),
      ),
      child: Text(
        l10n.devPreviewBanner,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _CompareRow(
            feature: l10n.documentsCount,
            free: '≤${AppConstants.freeDocumentLimit}',
            premium: l10n.unlimited,
          ),
          const Divider(height: 1),
          _CompareRow(feature: l10n.localEncryption, free: '✓', premium: '✓'),
          const Divider(height: 1),
          _CompareRow(feature: l10n.scanDocument, free: '✓', premium: '✓'),
          const Divider(height: 1),
          _CompareRow(feature: l10n.cloudBackup, free: '—', premium: '✓'),
          const Divider(height: 1),
          _CompareRow(feature: l10n.autoBackup, free: '—', premium: '✓'),
          const Divider(height: 1),
          _CompareRow(feature: l10n.multiDeviceRestore, free: '—', premium: '✓'),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.feature,
    required this.free,
    required this.premium,
  });

  final String feature;
  final String free;
  final String premium;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(feature, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: Text(
              free,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              premium,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.accentGold,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseButton extends StatelessWidget {
  const _PurchaseButton({
    required this.label,
    required this.onPressed,
    this.subtitle,
    this.highlighted = false,
    this.loading = false,
  });

  final String label;
  final String? subtitle;
  final bool highlighted;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: highlighted ? Colors.black : AppColors.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11,
                    color: highlighted
                        ? Colors.black54
                        : AppColors.textSecondary,
                  ),
                ),
            ],
          );

    if (highlighted) {
      return ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentGold,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        ),
        child: child,
      );
    }

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: AppColors.accentGold.withValues(alpha: 0.5)),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      ),
      child: child,
    );
  }
}
