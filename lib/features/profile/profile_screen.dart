import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';
import '../../domain/models.dart';

class ProfileScreen extends StatelessWidget {
  final CustomerProfile customer;
  final String currency;
  final bool hideBalance;
  final VoidCallback onToggleHideBalance;
  final VoidCallback onStartKyc;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenGallery;

  const ProfileScreen({
    super.key,
    required this.customer,
    required this.currency,
    required this.hideBalance,
    required this.onToggleHideBalance,
    required this.onStartKyc,
    required this.onOpenSettings,
    required this.onOpenGallery,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;

    final kycLabel = switch (customer.kycStatus) {
      KycVerificationStatus.notStarted => 'ID: Not started',
      KycVerificationStatus.inReview => 'ID: In review',
      KycVerificationStatus.verified => 'ID: Verified',
    };

    final kycStatusType = customer.kycStatus == KycVerificationStatus.verified
        ? WmStatusType.paidOrActive
        : WmStatusType.pending;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Profile', style: WmTypography.heading),
      ),
      body: ListView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        children: [
          Container(
            padding: const EdgeInsets.all(WmSpacing.md),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(WmRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: c.primary.withValues(alpha: 0.14),
                  child: Text(
                    customer.initials,
                    style: WmTypography.heading.copyWith(color: c.primary),
                  ),
                ),
                const SizedBox(width: WmSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.fullName,
                        style: WmTypography.title.copyWith(color: c.textPrimary),
                      ),
                      const SizedBox(height: WmSpacing.xxs),
                      Text(
                        '${customer.phoneMasked} • $currency account',
                        style: WmTypography.caption.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                WmStatusChip(label: kycLabel, status: kycStatusType),
              ],
            ),
          ),
          const SizedBox(height: WmSpacing.lg),
          Text(
            'Verification & security',
            style: WmTypography.heading.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: WmSpacing.xs),
          WmListRow(
            title: 'Identity verification',
            subtitle: customer.kycStatus == KycVerificationStatus.verified
                ? 'Identity verified'
                : 'Document and selfie liveness check',
            leadingIcon: Icons.verified_user_outlined,
            onTap: customer.kycStatus == KycVerificationStatus.verified
                ? null
                : onStartKyc,
            trailing: WmStatusChip(label: kycLabel, status: kycStatusType),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Hide balances by default',
              style: WmTypography.body.copyWith(color: c.textPrimary),
            ),
            subtitle: Text(
              'Mask dashboard and activity amounts',
              style: WmTypography.caption.copyWith(color: c.textSecondary),
            ),
            value: hideBalance,
            onChanged: (_) => onToggleHideBalance(),
          ),
          const SizedBox(height: WmSpacing.lg),
          Text(
            'Tools & preferences',
            style: WmTypography.heading.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: WmSpacing.xs),
          WmListRow(
            title: 'Settings & Debug',
            subtitle: 'Theme mode and edge-state test toggles',
            leadingIcon: Icons.tune_outlined,
            onTap: onOpenSettings,
          ),
          WmListRow(
            title: 'Component Gallery',
            subtitle: 'Inspect wm_ui tokens and interactive states',
            leadingIcon: Icons.grid_view_outlined,
            onTap: onOpenGallery,
          ),
        ],
      ),
    );
  }
}
