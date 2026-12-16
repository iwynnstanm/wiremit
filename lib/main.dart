import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wm_ui/wm_ui.dart';
import 'core/formatters.dart';
import 'data/seed_repository.dart';
import 'domain/models.dart';
import 'features/card/card_wallet_flow.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/gallery/gallery_screen.dart';
import 'features/identity/identity_flow.dart';
import 'features/settings/settings_screen.dart';
import 'services/secure_kyc_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WiremitApp());
}

class WiremitApp extends StatefulWidget {
  const WiremitApp({super.key});

  @override
  State<WiremitApp> createState() => _WiremitAppState();
}

class _WiremitAppState extends State<WiremitApp> with WidgetsBindingObserver {
  static const _prefTheme = 'wm_theme_mode';
  static const _prefHideBal = 'wm_hide_balance';

  final WiremitRepository _repo = AssetSeedRepository();
  final DebugFlags _flags = DebugFlags();
  final CardWalletController _walletController = CardWalletController();
  final SecureKycStorage _kycVault = SecureKycStorage();
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  ThemeMode _themeMode = ThemeMode.system;
  bool _hideBalance = false;
  bool _loading = true;
  String? _error;
  DashboardSnapshot? _snapshot;
  bool _backgroundObscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _walletController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hidden = state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (hidden) {
      _walletController.hideDetails();
    }
    if (mounted && _backgroundObscured != hidden) {
      setState(() => _backgroundObscured = hidden);
    }
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_prefTheme);
    final savedHide = prefs.getBool(_prefHideBal) ?? false;
    setState(() {
      _hideBalance = savedHide;
      if (savedTheme == 'light') _themeMode = ThemeMode.light;
      if (savedTheme == 'dark') _themeMode = ThemeMode.dark;
    });
    await _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final priorKyc = _snapshot?.customer.kycStatus;
      final priorCard = _snapshot?.card;
      final data =
      await _repo.loadDashboard(simulateError: _flags.forceDashboardError);
      setState(() {
        _snapshot = DashboardSnapshot(
          customer: data.customer.copyWith(kycStatus: priorKyc),
          currency: data.currency,
          balance: data.balance,
          updatedLabel: data.updatedLabel,
          card: priorCard ?? data.card,
          activities: data.activities,
        );
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTheme, mode.name);
  }

  Future<void> _toggleHideBalance() async {
    final next = !_hideBalance;
    setState(() => _hideBalance = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefHideBal, next);
  }

  void _openSeeAllActivity() {
    final snap = _snapshot;
    if (snap == null) return;
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text('All activity', style: WmTypography.heading),
          ),
          body: ListView.builder(
            itemExtent: 72,
            padding: const EdgeInsets.all(WmSpacing.screenPadding),
            itemCount: snap.activities.length,
            itemBuilder: (context, index) {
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
                      _hideBalance
                          ? '••••'
                          : WmFormatters.formatCurrency(
                        item.amount,
                        currency: item.currency,
                      ),
                      style: WmTypography.body.copyWith(
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    WmStatusChip(label: statusLabel, status: kind),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openCardFlow() {
    final snap = _snapshot;
    if (snap == null) return;
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => CardDetailsScreen(
          card: snap.card,
          holderName: snap.customer.fullName,
          controller: _walletController,
          onUpdateCard: (updated) {
            setState(() {
              _snapshot = DashboardSnapshot(
                customer: snap.customer,
                currency: snap.currency,
                balance: snap.balance,
                updatedLabel: snap.updatedLabel,
                card: updated,
                activities: snap.activities,
              );
            });
          },
          onStartAddToWallet: _openWalletConfirm,
        ),
      ),
    );
  }

  void _openWalletConfirm() {
    final snap = _snapshot;
    if (snap == null) return;
    final walletName = (!kIsWeb && Platform.isIOS)
        ? 'Apple Wallet'
        : 'Google Wallet';
    final chipLabel = (!kIsWeb && Platform.isIOS)
        ? 'In Apple Wallet'
        : 'In Google Wallet';
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => WalletConfirmScreen(
          card: snap.card,
          holderName: snap.customer.fullName,
          phoneMasked: snap.customer.phoneMasked,
          forceIneligible: _flags.forceCardIneligible,
          controller: _walletController,
          onAddedSuccess: () {
            final addedCard = snap.card.copyWith(
              inWallet: true,
              walletLabel: chipLabel,
            );
            setState(() {
              _snapshot = DashboardSnapshot(
                customer: snap.customer,
                currency: snap.currency,
                balance: snap.balance,
                updatedLabel: snap.updatedLabel,
                card: addedCard,
                activities: snap.activities,
              );
            });
            _navKey.currentState?.pushReplacement(
              MaterialPageRoute(
                builder: (_) => CardAddedScreen(
                  card: addedCard,
                  walletName: walletName,
                  onDone: () => _navKey.currentState?.popUntil((r) => r.isFirst),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openIdentityFlow() {
    final snap = _snapshot;
    if (snap == null) return;
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => IdentityDocumentScreen(
          vault: _kycVault,
          onNext: (docType, _) {
            _navKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => LivenessCheckScreen(
                  forceFailure: _flags.forceLivenessFailure,
                  vault: _kycVault,
                  onPassed: (_) {
                    _navKey.currentState?.push(
                      MaterialPageRoute(
                        builder: (_) => IdentityReviewScreen(
                          docType: docType,
                          onRetakeDoc: () => _navKey.currentState?.pop(),
                          onRetakeSelfie: () => _navKey.currentState?.pop(),
                          onSubmit: () async {
                            await _kycVault.wipeAll();
                            setState(() {
                              _snapshot = DashboardSnapshot(
                                customer: snap.customer.copyWith(
                                  kycStatus: KycVerificationStatus.inReview,
                                ),
                                currency: snap.currency,
                                balance: snap.balance,
                                updatedLabel: snap.updatedLabel,
                                card: snap.card,
                                activities: snap.activities,
                              );
                            });
                            _navKey.currentState?.popUntil((r) => r.isFirst);
                          },
                        ),
                      ),
                    );
                  },
                  onFailed: () {
                    _navKey.currentState?.pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => LivenessFailedScreen(
                          onRetry: () {
                            _navKey.currentState?.pop();
                            _openIdentityFlow();
                          },
                          onBack: () async {
                            await _kycVault.wipeAll();
                            _navKey.currentState?.popUntil((r) => r.isFirst);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Wiremit',
      theme: buildWmTheme(Brightness.light),
      darkTheme: buildWmTheme(Brightness.dark),
      themeMode: _themeMode,
      builder: (context, child) {
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            if (_backgroundObscured)
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: const Center(child: Icon(Icons.lock_outline, size: 48)),
                ),
              ),
          ],
        );
      },
      home: DashboardScreen(
        loading: _loading,
        error: _error,
        snapshot: _snapshot,
        hideBalance: _hideBalance,
        onRefresh: _loadDashboard,
        onToggleHideBalance: _toggleHideBalance,
        onStartKyc: _openIdentityFlow,
        onOpenCard: _openCardFlow,
        onSeeAllActivity: _openSeeAllActivity,
        onOpenGallery: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => ComponentGalleryScreen(
              themeMode: _themeMode,
              onThemeModeChanged: _setThemeMode,
            ),
          ),
        ),
        onOpenSettings: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => SettingsDebugScreen(
              themeMode: _themeMode,
              onThemeModeChanged: _setThemeMode,
              flags: _flags,
            ),
          ),
        ),
      ),
    );
  }
}

class _AllActivityScreen extends StatefulWidget {
  final List<ActivityItem> activities;
  final bool hideBalance;

  const _AllActivityScreen({
    required this.activities,
    required this.hideBalance,
  });

  @override
  State<_AllActivityScreen> createState() => _AllActivityScreenState();
}

class _AllActivityScreenState extends State<_AllActivityScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final filtered = _filter == 'all'
        ? widget.activities
        : widget.activities.where((a) => a.status == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('All activity', style: WmTypography.heading),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: WmSpacing.screenPadding,
              vertical: WmSpacing.xs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in const [
                    ('all', 'All'),
                    ('paid', 'Paid'),
                    ('pending', 'Pending'),
                    ('failed', 'Failed'),
                  ]) ...[
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: _filter == entry.$1,
                      onSelected: (_) => setState(() => _filter = entry.$1),
                    ),
                    const SizedBox(width: WmSpacing.xs),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemExtent: 72,
              padding: const EdgeInsets.all(WmSpacing.screenPadding),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final item = filtered[index];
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
                        widget.hideBalance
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
            ),
          ),
        ],
      ),
    );
  }
}

