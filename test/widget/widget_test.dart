import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:wiremit/domain/models.dart';
import 'package:wiremit/features/card/card_wallet_flow.dart';
import 'package:wiremit/features/dashboard/dashboard_screen.dart';
import 'package:wm_ui/wm_ui.dart';

class _FakeLocalAuth implements LocalAuthentication {
  final bool _allow;

  _FakeLocalAuth(this._allow);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #authenticate) {
      return Future<bool>.value(_allow);
    }
    if (invocation.memberName == #canCheckBiometrics ||
        invocation.memberName == #isDeviceSupported ||
        invocation.memberName == #deviceSupportsBiometrics ||
        invocation.memberName == #stopAuthentication) {
      return Future<bool>.value(true);
    }
    if (invocation.memberName == #getAvailableBiometrics) {
      return Future<List<BiometricType>>.value(const <BiometricType>[]);
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: buildWmTheme(Brightness.light),
      darkTheme: buildWmTheme(Brightness.dark),
      home: child,
    );
  }

  testWidgets('Dashboard renders error state and triggers Retry', (tester) async {
    var retried = false;

    await tester.pumpWidget(
      wrapWithTheme(
        DashboardScreen(
          loading: false,
          error: 'Network timeout while loading dashboard.',
          snapshot: null,
          hideBalance: false,
          onRefresh: () => retried = true,
          onToggleHideBalance: () {},
          onStartKyc: () {},
          onOpenCard: () {},
          onOpenGallery: () {},
          onOpenSettings: () {},
        ),
      ),
    );

    expect(find.text('Network timeout while loading dashboard.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets(
    'Card details reveals masked PAN on auth success, keeps hidden on auth failure, and toggles hide balance on Dashboard',
        (tester) async {
      var balanceHidden = false;
      const sampleCard = WiremitCardModel(
        id: 'card_4417',
        brand: 'Wiremit Visa',
        last4: '4417',
        maskedPan: '•••• •••• •••• 4417',
        fullPan: '4532 8910 3301 4417',
        expiry: '08/29',
        cvv: '842',
        status: 'Active',
        inWallet: false,
        contactlessEnabled: true,
        onlinePaymentsEnabled: true,
      );

      const sampleSnap = DashboardSnapshot(
        customer: CustomerProfile(
          id: 'c1',
          fullName: 'Rudo Moyo',
          firstName: 'Rudo',
          initials: 'RM',
          phoneMasked: '+263 77 *** 4567',
          kycStatus: KycVerificationStatus.notStarted,
        ),
        currency: 'USD',
        balance: 1240.50,
        updatedLabel: 'Updated just now',
        card: sampleCard,
        activities: [],
      );

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return wrapWithTheme(
              DashboardScreen(
                loading: false,
                error: null,
                snapshot: sampleSnap,
                hideBalance: balanceHidden,
                onRefresh: () {},
                onToggleHideBalance: () =>
                    setState(() => balanceHidden = !balanceHidden),
                onStartKyc: () {},
                onOpenCard: () {},
                onOpenGallery: () {},
                onOpenSettings: () {},
              ),
            );
          },
        ),
      );

      expect(find.text('USD 1,240.50'), findsOneWidget);
      await tester.tap(find.byKey(const Key('hide_balance_btn')));
      await tester.pump();
      expect(find.text('••••••'), findsOneWidget);

      final deniedCtrl = CardWalletController(auth: _FakeLocalAuth(false));
      await tester.pumpWidget(
        wrapWithTheme(
          CardDetailsScreen(
            card: sampleCard,
            holderName: 'Rudo Moyo',
            controller: deniedCtrl,
            onUpdateCard: (_) {},
            onStartAddToWallet: () {},
          ),
        ),
      );

      await tester.tap(find.text('Show details'));
      await tester.pumpAndSettle();
      expect(find.text('•••• •••• •••• 4417'), findsOneWidget);
      expect(find.text('4532 8910 3301 4417'), findsNothing);
      expect(deniedCtrl.revealed, isFalse);
      expect(deniedCtrl.authError, isNotNull);
      deniedCtrl.dispose();

      final allowedCtrl = CardWalletController(auth: _FakeLocalAuth(true));
      await tester.pumpWidget(
        wrapWithTheme(
          CardDetailsScreen(
            card: sampleCard,
            holderName: 'Rudo Moyo',
            controller: allowedCtrl,
            onUpdateCard: (_) {},
            onStartAddToWallet: () {},
          ),
        ),
      );

      expect(find.text('•••• •••• •••• 4417'), findsOneWidget);
      await tester.tap(find.text('Show details'));
      await tester.pumpAndSettle();
      expect(find.text('4532 8910 3301 4417'), findsOneWidget);
      expect(allowedCtrl.revealed, isTrue);
      allowedCtrl.dispose();
    },
  );
}
