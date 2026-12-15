import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';
import '../../data/seed_repository.dart';

class SettingsDebugScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final DebugFlags flags;

  const SettingsDebugScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.flags,
  });

  @override
  State<SettingsDebugScreen> createState() => _SettingsDebugScreenState();
}

class _SettingsDebugScreenState extends State<SettingsDebugScreen> {
  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Debug', style: WmTypography.heading)),
      body: ListView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        children: [
          Text('Appearance', style: WmTypography.heading.copyWith(color: c.textPrimary)),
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
          Text('Debug switches', style: WmTypography.heading.copyWith(color: c.textPrimary)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Force dashboard load failure'),
            value: widget.flags.forceDashboardError,
            onChanged: (v) => setState(() => widget.flags.forceDashboardError = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Force liveness check failure'),
            value: widget.flags.forceLivenessFailure,
            onChanged: (v) => setState(() => widget.flags.forceLivenessFailure = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Force card wallet ineligible'),
            value: widget.flags.forceCardIneligible,
            onChanged: (v) => setState(() => widget.flags.forceCardIneligible = v),
          ),
        ],
      ),
    );
  }
}
