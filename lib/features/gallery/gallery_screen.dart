import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

class ComponentGalleryScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const ComponentGalleryScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  bool _iosWallet = true;

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Component Gallery', style: WmTypography.heading)),
      body: ListView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        children: [
          Text('Theme mode', style: WmTypography.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: WmSpacing.xs),
          WmSegmentedControl<ThemeMode>(
            selected: widget.themeMode,
            onChanged: widget.onThemeModeChanged,
            segments: const [
              (ThemeMode.system, 'System'),
              (ThemeMode.light, 'Light'),
              (ThemeMode.dark, 'Dark'),
            ],
          ),
          const SizedBox(height: WmSpacing.lg),
          Text('Buttons', style: WmTypography.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: WmSpacing.xs),
          WmButton(label: 'Primary active', onPressed: () {}),
          const SizedBox(height: WmSpacing.xs),
          const WmButton(label: 'Primary disabled', onPressed: null),
          const SizedBox(height: WmSpacing.xs),
          WmButton(label: 'Secondary', variant: WmButtonVariant.secondary, onPressed: () {}),
          const SizedBox(height: WmSpacing.lg),
          Text('Wallet button', style: WmTypography.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: WmSpacing.xs),
          WmWalletButton(forceAppleStyle: _iosWallet, onPressed: () {}),
          WmButton(
            label: _iosWallet ? 'Preview Google Wallet' : 'Preview Apple Wallet',
            variant: WmButtonVariant.text,
            onPressed: () => setState(() => _iosWallet = !_iosWallet),
          ),
          const SizedBox(height: WmSpacing.lg),
          Text('Amount & Status chips', style: WmTypography.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: WmSpacing.xs),
          const WmAmountDisplay(formattedAmount: 'USD 1,240.50'),
          const SizedBox(height: WmSpacing.xs),
          const Wrap(
            spacing: WmSpacing.xs,
            runSpacing: WmSpacing.xs,
            children: [
              WmStatusChip(label: 'Pending', status: WmStatusType.pending),
              WmStatusChip(label: 'Active', status: WmStatusType.paidOrActive),
              WmStatusChip(label: 'Failed', status: WmStatusType.failed),
              WmStatusChip(label: 'Cancelled', status: WmStatusType.cancelled),
            ],
          ),
          const SizedBox(height: WmSpacing.lg),
          Text('Code input & Stepper', style: WmTypography.heading.copyWith(color: c.textPrimary)),
          const SizedBox(height: WmSpacing.xs),
          const WmStepIndicator(currentStep: 2, totalSteps: 3),
          const SizedBox(height: WmSpacing.md),
          WmCodeInput(onCompleted: (_) {}, errorText: 'Example validation state'),
        ],
      ),
    );
  }
}
