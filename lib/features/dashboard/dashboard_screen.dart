import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';
import '../../core/formatters.dart';
import '../../domain/models.dart';

enum DashboardNavTab { home, cards, activity, profile }

class DashboardScreen extends StatelessWidget {
  final bool loading;
  final String? error;
  final DashboardSnapshot? snapshot;
  final bool hideBalance;
  final DashboardNavTab activeTab;
  final ValueChanged<DashboardNavTab> onSelectTab;
  final VoidCallback onRefresh;
  final VoidCallback onToggleHideBalance;
  final VoidCallback onStartKyc;
  final VoidCallback onOpenCard;
  final VoidCallback? onSeeAllActivity;
  final VoidCallback onOpenGallery;
  final VoidCallback onOpenSettings;

  const DashboardScreen({
    super.key,
    required this.loading,
    required this.error,
    required this.snapshot,
    required this.hideBalance,
    this.activeTab = DashboardNavTab.home,
    this.onSelectTab = _noopTab,
    required this.onRefresh,
    required this.onToggleHideBalance,
    required this.onStartKyc,
    required this.onOpenCard,
    this.onSeeAllActivity,
    required this.onOpenGallery,
    required this.onOpenSettings,
  });

  static void _noopTab(DashboardNavTab _) {}

  String _timeGreeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _defaultInWalletLabel() {
    if (!kIsWeb && Platform.isIOS) return 'In Apple Wallet';
    return 'In Google Wallet';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final snap = snapshot;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard', style: WmTypography.heading),
        actions: [
          IconButton(
            tooltip: 'Component Gallery',
            icon: const Icon(Icons.grid_view_outlined, size: 24),
            onPressed: onOpenGallery,
          ),
          IconButton(
            tooltip: 'Settings & Debug',
            icon: const Icon(Icons.tune_outlined, size: 24),
            onPressed: onOpenSettings,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(WmSpacing.screenPadding),
              sliver: SliverList.list(
                children: [
                  if (loading)
                    ...List.generate(
                      4,
                          (i) => Container(
                        height: i == 1 ? 116 : 72,
                        margin: const EdgeInsets.only(bottom: WmSpacing.md),
                        decoration: BoxDecoration(
                          color: c.border.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(WmRadius.card),
                        ),
                      ),
                    )
                  else if (error != null || snap == null)
                    Container(
                      padding: const EdgeInsets.all(WmSpacing.lg),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(WmRadius.card),
                        border: Border.all(color: c.error),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.error_outline, size: 24, color: c.error),
                          const SizedBox(height: WmSpacing.xs),
                          Text(
                            error ?? 'Could not load dashboard.',
                            textAlign: TextAlign.center,
                            style: WmTypography.body.copyWith(color: c.textPrimary),
                          ),
                          const SizedBox(height: WmSpacing.md),
                          WmButton(label: 'Retry', onPressed: onRefresh),
                        ],
                      ),
                    )
                  else ...[
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: c.primary.withValues(alpha: 0.14),
                            child: Text(
                              snap.customer.initials,
                              style: WmTypography.heading.copyWith(color: c.primary),
                            ),
                          ),
                          const SizedBox(width: WmSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _timeGreeting(DateTime.now()),
                                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                                ),
                                Text(
                                  snap.customer.fullName,
                                  style: WmTypography.title.copyWith(color: c.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          WmStatusChip(
                            label: switch (snap.customer.kycStatus) {
                              KycVerificationStatus.notStarted => 'ID: Not started',
                              KycVerificationStatus.inReview => 'ID: In review',
                              KycVerificationStatus.verified => 'ID: Verified',
                            },
                            status: snap.customer.kycStatus == KycVerificationStatus.verified
                                ? WmStatusType.paidOrActive
                                : WmStatusType.pending,
                          ),
                        ],
                      ),
                      const SizedBox(height: WmSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(WmSpacing.md),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(WmRadius.card),
                          border: Border.all(color: c.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Available balance',
                                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                                ),
                                IconButton(
                                  key: const Key('hide_balance_btn'),
                                  tooltip: hideBalance ? 'Show balance' : 'Hide balance',
                                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                                  onPressed: onToggleHideBalance,
                                  icon: Icon(
                                    hideBalance
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 24,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            WmAmountDisplay(
                              formattedAmount: WmFormatters.formatCurrency(
                                snap.balance,
                                currency: snap.currency,
                              ),
                              isHidden: hideBalance,
                            ),
                            const SizedBox(height: WmSpacing.xxs),
                            Text(
                              snap.updatedLabel,
                              style: WmTypography.caption.copyWith(color: c.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      if (snap.customer.kycStatus != KycVerificationStatus.verified) ...[
                        const SizedBox(height: WmSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(WmSpacing.md),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(WmRadius.card),
                            border: Border.all(color: c.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  snap.customer.kycStatus == KycVerificationStatus.inReview
                                      ? 'Identity verification is under review.'
                                      : 'Verify your identity to unlock your card',
                                  style: WmTypography.body.copyWith(color: c.textPrimary),
                                ),
                              ),
                              WmButton(
                                label: snap.customer.kycStatus == KycVerificationStatus.inReview
                                    ? 'View'
                                    : 'Start',
                                variant: WmButtonVariant.text,
                                onPressed: onStartKyc,
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: WmSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Your card', style: WmTypography.heading.copyWith(color: c.textPrimary)),
                          WmButton(
                            label: 'Manage',
                            variant: WmButtonVariant.text,
                            onPressed: onOpenCard,
                          ),
                        ],
                      ),
                      WmListRow(
                        key: const Key('card_summary_row'),
                        title: snap.card.brand,
                        subtitle: snap.card.maskedPan,
                        leadingIcon: Icons.credit_card_outlined,
                        onTap: onOpenCard,
                        trailing: WmStatusChip(
                          label: snap.card.inWallet
                              ? (snap.card.walletLabel ?? _defaultInWalletLabel())
                              : 'Not in wallet',
                          status: snap.card.inWallet
                              ? WmStatusType.paidOrActive
                              : WmStatusType.pending,
                        ),
                      ),
                      const SizedBox(height: WmSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent activity',
                            style: WmTypography.heading.copyWith(color: c.textPrimary),
                          ),
                          if (onSeeAllActivity != null)
                            WmButton(
                              key: const Key('see_all_activity_btn'),
                              label: 'See all',
                              variant: WmButtonVariant.text,
                              onPressed: onSeeAllActivity,
                            ),
                        ],
                      ),
                      const SizedBox(height: WmSpacing.xs),
                    ],
                ],
              ),
            ),
            if (!loading && error == null && snap != null)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: WmSpacing.screenPadding),
                sliver: SliverFixedExtentList(
                  itemExtent: 72,
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final item = snap.activities[index];
                      final kind = switch (item.status) {
                        'pending' => WmStatusType.pending,
                        'failed' => WmStatusType.failed,
                        'cancelled' => WmStatusType.cancelled,
                        _ => WmStatusType.paidOrActive,
                      };
                      final statusLabel = switch (item.status) {
                        'pending' => 'Pending',
                        'failed' => 'Failed',
                        'cancelled' => 'Cancelled',
                        _ => 'Paid',
                      };
                      return WmListRow(
                        title: item.title,
                        subtitle: item.timestamp,
                        leadingIcon: Icons.receipt_long_outlined,
                        onTap: () {},
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              hideBalance
                                  ? '••••'
                                  : WmFormatters.formatCurrency(
                                item.amount,
                                currency: item.currency,
                              ),
                              style: WmTypography.body.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            WmStatusChip(label: statusLabel, status: kind),
                          ],
                        ),
                      );
                    },
                    childCount: snap.activities.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('dashboard_bottom_nav'),
        selectedIndex: activeTab.index,
        backgroundColor: c.surface,
        indicatorColor: c.primary.withValues(alpha: 0.14),
        onDestinationSelected: (idx) => onSelectTab(DashboardNavTab.values[idx]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.credit_card_outlined),
            selectedIcon: Icon(Icons.credit_card),
            label: 'Cards',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
