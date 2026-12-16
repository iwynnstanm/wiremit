import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:wiremit/core/formatters.dart';
import 'package:wiremit/core/validators.dart';
import 'package:wiremit/features/card/card_wallet_flow.dart';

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
  group('Formatters and validators', () {
    test('formats currency and countdown cleanly', () {
      expect(WmFormatters.formatCurrency(1240.5), 'USD 1,240.50');
      expect(WmFormatters.formatCountdown(42), '0:42');
      expect(WmFormatters.maskPanLast4('4417'), '•••• •••• •••• 4417');
    });

    test('validates 6-digit OTP and document uploads', () {
      expect(WmValidators.validateOtp('123456'), isNull);
      expect(WmValidators.validateOtp('123'), isNotNull);
      expect(
        WmValidators.validateDocumentFile(fileName: 'id.png', fileBytes: 1024),
        isNull,
      );
      expect(
        WmValidators.validateDocumentFile(fileName: 'id.exe', fileBytes: 1024),
        isNotNull,
      );
      expect(
        WmValidators.validateDocumentFile(
          fileName: 'id.pdf',
          fileBytes: 6 * 1024 * 1024,
        ),
        isNotNull,
      );
    });
  });

  group('CardWalletController', () {
    test('rejects 000000 three times and sets failureReason', () async {
      final ctrl = CardWalletController();
      ctrl.resetOtp();

      expect(
        await ctrl.verifyOtp(code: '000000', forceIneligible: false),
        isFalse,
      );
      expect(ctrl.otpError, contains('2 attempts left'));

      expect(
        await ctrl.verifyOtp(code: '000000', forceIneligible: false),
        isFalse,
      );
      expect(ctrl.otpError, contains('1 attempts left'));

      expect(
        await ctrl.verifyOtp(code: '000000', forceIneligible: false),
        isFalse,
      );
      expect(ctrl.failureReason, isNotNull);
      ctrl.dispose();
    });

    test('accepts valid 6-digit code', () async {
      final ctrl = CardWalletController();
      final ok = await ctrl.verifyOtp(code: '481920', forceIneligible: false);
      expect(ok, isTrue);
      expect(ctrl.failureReason, isNull);
      ctrl.dispose();
    });

    test('reveals card details on auth success and hides on hideDetails()', () async {
      final ctrl = CardWalletController(auth: _FakeLocalAuth(true));
      final ok = await ctrl.revealWithAuth();
      expect(ok, isTrue);
      expect(ctrl.revealed, isTrue);
      expect(ctrl.authError, isNull);

      ctrl.hideDetails();
      expect(ctrl.revealed, isFalse);
      ctrl.dispose();
    });

    test('keeps details hidden and sets authError when auth fails', () async {
      final ctrl = CardWalletController(auth: _FakeLocalAuth(false));
      final ok = await ctrl.revealWithAuth();
      expect(ok, isFalse);
      expect(ctrl.revealed, isFalse);
      expect(ctrl.authError, isNotNull);
      expect(ctrl.authError, isNotEmpty);
      ctrl.dispose();
    });
  });
}
