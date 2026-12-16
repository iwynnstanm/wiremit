import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:wm_ui/wm_ui.dart';
import '../../core/formatters.dart';
import '../../domain/models.dart';

class CardWalletController extends ChangeNotifier {
  final LocalAuthentication _auth;
  bool _revealed = false;
  int _secondsLeft = 0;
  Timer? _timer;
  int _otpAttempts = 0;
  String? _otpError;
  String? _failureReason;
  String? _authError;
  bool _processing = false;

  CardWalletController({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  bool get revealed => _revealed;
  int get secondsLeft => _secondsLeft;
  String? get otpError => _otpError;
  String? get failureReason => _failureReason;
  String? get authError => _authError;
  bool get processing => _processing;

  Future<bool> revealWithAuth({bool skipPromptInTest = false}) async {
    _authError = null;
    var ok = skipPromptInTest;
    if (!ok) {
      try {
        ok = await _auth.authenticate(
          localizedReason: 'Confirm your identity to view card details',
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
          ),
        );
      } catch (_) {
        ok = false;
      }
    }
    if (!ok) {
      _authError = 'Authentication failed or was cancelled.';
      notifyListeners();
      return false;
    }

    _revealed = true;
    _secondsLeft = 30;
    notifyListeners();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        hideDetails();
      } else {
        _secondsLeft--;
        notifyListeners();
      }
    });
    return true;
  }

  void hideDetails() {
    _timer?.cancel();
    _timer = null;
    final hadState = _revealed || _secondsLeft != 0 || _authError != null;
    _revealed = false;
    _secondsLeft = 0;
    _authError = null;
    if (hadState) {
      notifyListeners();
    }
  }

  void resetOtp() {
    _otpAttempts = 0;
    _otpError = null;
    _failureReason = null;
    _processing = false;
    notifyListeners();
  }

  Future<bool> verifyOtp({
    required String code,
    required bool forceIneligible,
  }) async {
    if (forceIneligible) {
      _failureReason = 'This card is not eligible for digital wallet provisioning.';
      notifyListeners();
      return false;
    }
    if (code.length != 6) {
      _otpError = 'Enter all 6 digits.';
      notifyListeners();
      return false;
    }
    if (code == '000000') {
      _otpAttempts++;
      if (_otpAttempts >= 3) {
        _failureReason =
        'Three incorrect codes were entered. Wallet provisioning is locked for this attempt.';
      } else {
        _otpError =
        'Incorrect verification code (${3 - _otpAttempts} attempts left).';
      }
      notifyListeners();
      return false;
    }

    _otpError = null;
    _failureReason = null;
    _processing = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    _processing = false;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class CardDetailsScreen extends StatelessWidget {
  final WiremitCardModel card;
  final String holderName;
  final CardWalletController controller;
  final ValueChanged<WiremitCardModel> onUpdateCard;
  final VoidCallback onStartAddToWallet;
  final bool allowTestAuthBypass;

  const CardDetailsScreen({
    super.key,
    required this.card,
    required this.holderName,
    required this.controller,
    required this.onUpdateCard,
    required this.onStartAddToWallet,
    this.allowTestAuthBypass = false,
  });

  String _defaultInWalletLabel() {
    if (!kIsWeb && Platform.isIOS) return 'In Apple Wallet';
    return 'In Google Wallet';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Your card', style: WmTypography.heading),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(WmSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WmCardTile(
                  maskedNumber: card.maskedPan,
                  fullNumber: card.fullPan,
                  cardHolder: holderName.toUpperCase(),
                  expiry: card.expiry,
                  cvv: card.cvv,
                  revealed: controller.revealed,
                  trailingBadge: card.frozen
                      ? const WmStatusChip(
                    label: 'Frozen',
                    status: WmStatusType.cancelled,
                  )
                      : null,
                ),
                if (controller.revealed) ...[
                  const SizedBox(height: WmSpacing.xs),
                  Text(
                    'Details auto-hide in ${controller.secondsLeft}s',
                    style: WmTypography.caption.copyWith(color: c.warning),
                  ),
                ],
                if (controller.authError != null) ...[
                  const SizedBox(height: WmSpacing.xs),
                  Text(
                    controller.authError!,
                    style: WmTypography.caption.copyWith(color: c.error),
                  ),
                ],
                const SizedBox(height: WmSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: WmButton(
                        label: card.frozen ? 'Unfreeze' : 'Freeze',
                        variant: WmButtonVariant.secondary,
                        onPressed: () => onUpdateCard(
                          card.copyWith(frozen: !card.frozen),
                        ),
                      ),
                    ),
                    const SizedBox(width: WmSpacing.sm),
                    Expanded(
                      child: WmButton(
                        label: controller.revealed ? 'Hide' : 'Show details',
                        variant: WmButtonVariant.secondary,
                        onPressed: () {
                          if (controller.revealed) {
                            controller.hideDetails();
                          } else {
                            controller.revealWithAuth(
                              skipPromptInTest: allowTestAuthBypass,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: WmSpacing.md),
                if (!card.inWallet)
                  WmWalletButton(onPressed: onStartAddToWallet)
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(WmSpacing.md),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(WmRadius.card),
                      border: Border.all(color: c.border),
                    ),
                    child: Text(
                      card.walletLabel ?? _defaultInWalletLabel(),
                      style: WmTypography.body.copyWith(color: c.success),
                    ),
                  ),
                const SizedBox(height: WmSpacing.lg),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Contactless payments', style: WmTypography.body),
                  value: card.contactlessEnabled,
                  onChanged: (v) =>
                      onUpdateCard(card.copyWith(contactlessEnabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Online payments', style: WmTypography.body),
                  value: card.onlinePaymentsEnabled,
                  onChanged: (v) =>
                      onUpdateCard(card.copyWith(onlinePaymentsEnabled: v)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class WalletConfirmScreen extends StatefulWidget {
  final WiremitCardModel card;
  final String holderName;
  final String phoneMasked;
  final bool forceIneligible;
  final CardWalletController controller;
  final VoidCallback onAddedSuccess;

  const WalletConfirmScreen({
    super.key,
    required this.card,
    required this.holderName,
    required this.phoneMasked,
    required this.forceIneligible,
    required this.controller,
    required this.onAddedSuccess,
  });

  @override
  State<WalletConfirmScreen> createState() => _WalletConfirmScreenState();
}

class _WalletConfirmScreenState extends State<WalletConfirmScreen> {
  String _code = '';
  bool _acceptedTerms = false;
  int _resendSeconds = 42;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.resetOtp();
    _startResend();
  }

  void _startResend() {
    _resendTimer?.cancel();
    _resendSeconds = 42;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendSeconds <= 0) {
        t.cancel();
      } else if (mounted) {
        setState(() => _resendSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final walletName = (!kIsWeb && Platform.isIOS) ? 'Apple Wallet' : 'Google Wallet';


    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        if (widget.controller.failureReason != null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Wallet provisioning', style: WmTypography.heading,),),
            body: Padding(
              padding: const EdgeInsets.all(WmSpacing.screenPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: c.error),
                  const SizedBox(height: WmSpacing.md),
                  Text(
                    'Card not added',
                    style: WmTypography.title.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: WmSpacing.xs),
                  Text(
                    widget.controller.failureReason!,
                    textAlign: TextAlign.center,
                    style: WmTypography.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: WmSpacing.lg),
                  WmButton(
                    label: 'Done',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text('Add to $walletName', style: WmTypography.heading),
          ),
          body: Padding(
            padding: const EdgeInsets.all(WmSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WmListRow(
                  title: '${widget.card.brand} ${widget.card.maskedPan}',
                  subtitle:
                  '${widget.holderName.toUpperCase()} • Expires ${widget.card.expiry}',
                  leadingIcon: Icons.credit_card_outlined,
                ),
                const SizedBox(height: WmSpacing.lg),
                Text(
                  "Confirm it's you",
                  style: WmTypography.title.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: WmSpacing.xxs),
                Text(
                  'We sent a 6-digit code to ${widget.phoneMasked}.',
                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: WmSpacing.md),
                WmCodeInput(
                  onChanged: (v) => setState(() => _code = v),
                  onCompleted: (v) => setState(() => _code = v),
                  errorText: widget.controller.otpError,
                ),
                const SizedBox(height: WmSpacing.xs),
                Text(
                  _resendSeconds > 0
                      ? 'Resend code in ${WmFormatters.formatCountdown(_resendSeconds)}'
                      : 'Code expired — tap to resend',
                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: WmSpacing.md),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _acceptedTerms,
                  onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
                  title: Text(
                    'I agree to the card terms for digital wallets',
                    style: WmTypography.caption.copyWith(color: c.textPrimary),
                  ),
                ),
                const Spacer(),
                WmButton(
                  label: 'Verify and add card',
                  isLoading: widget.controller.processing,
                  onPressed: (!_acceptedTerms || _code.length < 6)
                      ? null
                      : () async {
                    final ok = await widget.controller.verifyOtp(
                      code: _code,
                      forceIneligible: widget.forceIneligible,
                    );
                    if (ok && context.mounted) {
                      widget.onAddedSuccess();
                    }
                  },
                ),
                const SizedBox(height: WmSpacing.xs),
                Center(
                  child: WmButton(
                    label: 'Cancel',
                    variant: WmButtonVariant.text,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CardAddedScreen extends StatelessWidget {
  final WiremitCardModel card;
  final String walletName;
  final VoidCallback onDone;

  const CardAddedScreen({
    super.key,
    required this.card,
    required this.walletName,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Card added', style: WmTypography.heading),),
      body: Padding(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: c.success),
            const SizedBox(height: WmSpacing.md),
            Text(
              'Added to $walletName',
              style: WmTypography.title.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: WmSpacing.xs),
            Text(
              '${card.brand} ending in ${card.last4} is ready for contactless and online payments.',
              textAlign: TextAlign.center,
              style: WmTypography.body.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpacing.xl),
            WmButton(label: 'Back to dashboard', onPressed: onDone),
          ],
        ),
      ),
    );
  }
}
