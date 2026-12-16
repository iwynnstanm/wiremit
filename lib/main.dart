import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wm_ui/wm_ui.dart';
import 'data/seed_repository.dart';
import 'domain/models.dart';
import 'features/activity/activity_screen.dart';
import 'features/card/card_wallet_flow.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/gallery/gallery_screen.dart';
import 'features/identity/identity_flow.dart';
import 'features/profile/profile_screen.dart';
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

  int _tabIndex = 0;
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

  void _updateCard(WiremitCardModel updated) {
    final snap = _snapshot;
    if (snap == null) return;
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
            _updateCard(addedCard);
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

  void _openGallery() {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => ComponentGalleryScreen(
          themeMode: _themeMode,
          onThemeModeChanged: _setThemeMode,
        ),
      ),
    );
  }

  void _openSettings() {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => SettingsDebugScreen(
          themeMode: _themeMode,
          onThemeModeChanged: _setThemeMode,
          flags: _flags,
        ),
      ),
    );
  }

  Widget _buildShell(BuildContext context) {
    final c = context.wmColors;
    final snap = _snapshot;

    final homeScreen = DashboardScreen(
      loading: _loading,
      error: _error,
      snapshot: snap,
      hideBalance: _hideBalance,
      onRefresh: _loadDashboard,
      onToggleHideBalance: _toggleHideBalance,
      onStartKyc: _openIdentityFlow,
      onOpenCard: () => setState(() => _tabIndex = 1),
      onSeeAllActivity: () => setState(() => _tabIndex = 2),
      onOpenGallery: _openGallery,
      onOpenSettings: _openSettings,
    );

    final cardsScreen = snap == null
        ? homeScreen
        : CardDetailsScreen(
      card: snap.card,
      holderName: snap.customer.fullName,
      controller: _walletController,
      onUpdateCard: _updateCard,
      onStartAddToWallet: _openWalletConfirm,
    );

    final activityScreen = snap == null
        ? homeScreen
        : ActivityScreen(
      activities: snap.activities,
      hideBalance: _hideBalance,
      onRefresh: _loadDashboard,
    );

    final profileScreen = snap == null
        ? homeScreen
        : ProfileScreen(
      customer: snap.customer,
      currency: snap.currency,
      hideBalance: _hideBalance,
      onToggleHideBalance: _toggleHideBalance,
      onStartKyc: _openIdentityFlow,
      onOpenSettings: _openSettings,
      onOpenGallery: _openGallery,
    );

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          homeScreen,
          cardsScreen,
          activityScreen,
          profileScreen,
        ],
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('main_bottom_nav'),
        selectedIndex: _tabIndex,
        backgroundColor: c.surface,
        indicatorColor: c.primary.withValues(alpha: 0.14),
        onDestinationSelected: (idx) {
          if (idx != 1) {
            _walletController.hideDetails();
          }
          setState(() => _tabIndex = idx);
        },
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
      home: Builder(builder: _buildShell),
    );
  }
}
