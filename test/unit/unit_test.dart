import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/core/formatters.dart';
import 'package:wiremit/core/validators.dart';
import 'package:wiremit/features/identity/liveness_sequence_controller.dart';

void main() {
  group('Formatters', () {
    test('formats USD amounts with tabular-friendly thousands and decimals', () {
      expect(WmFormatters.formatCurrency(1240.5), 'USD 1,240.50');
      expect(WmFormatters.formatCurrency(0), 'USD 0.00');
    });

    test('formats countdown and masked card last 4', () {
      expect(WmFormatters.formatCountdown(42), '0:42');
      expect(WmFormatters.formatCountdown(5), '0:05');
      expect(WmFormatters.maskPanLast4('4417'), '•••• •••• •••• 4417');
    });
  });

  group('Validators', () {
    test('validates 6-digit OTP codes', () {
      expect(WmValidators.validateOtp('481920'), isNull);
      expect(WmValidators.validateOtp('12345'), isNotNull);
      expect(WmValidators.validateOtp('abcdef'), isNotNull);
    });

    test('validates document extension and 5 MB max size', () {
      expect(
        WmValidators.validateDocumentFile(fileName: 'passport.jpg', fileBytes: 500000),
        isNull,
      );
      expect(
        WmValidators.validateDocumentFile(fileName: 'scan.pdf', fileBytes: 5 * 1024 * 1024),
        isNull,
      );
      expect(
        WmValidators.validateDocumentFile(fileName: 'malware.exe', fileBytes: 100),
        isNotNull,
      );
      expect(
        WmValidators.validateDocumentFile(
          fileName: 'huge.png',
          fileBytes: 5 * 1024 * 1024 + 1,
        ),
        isNotNull,
      );
    });
  });

  group('LivenessSequenceController', () {
    test('passes when all prompts complete within timeout', () async {
      var hapticsCount = 0;
      final controller = LivenessSequenceController(
        customPrompts: const [
          LivenessPrompt.lookStraight,
          LivenessPrompt.blink,
        ],
        stepDuration: const Duration(milliseconds: 100),
        sessionTimeout: const Duration(seconds: 5),
        onStepPassed: () => hapticsCount++,
      );

      await Future<void>.delayed(const Duration(milliseconds: 350));

      expect(controller.outcome, LivenessOutcome.passed);
      expect(hapticsCount, 2);
      controller.dispose();
    });

    test('times out when sessionTimeout elapses before completion', () async {
      final controller = LivenessSequenceController(
        customPrompts: const [
          LivenessPrompt.lookStraight,
          LivenessPrompt.blink,
          LivenessPrompt.turnLeft,
          LivenessPrompt.smile,
        ],
        stepDuration: const Duration(milliseconds: 300),
        sessionTimeout: const Duration(milliseconds: 150),
      );

      await Future<void>.delayed(const Duration(milliseconds: 220));

      expect(controller.outcome, LivenessOutcome.timedOut);
      expect(controller.errorMessage, isNotNull);
      controller.dispose();
    });

    test('fails when forceFailure is enabled', () async {
      final controller = LivenessSequenceController(
        customPrompts: const [
          LivenessPrompt.lookStraight,
          LivenessPrompt.turnRight,
        ],
        forceFailure: true,
        stepDuration: const Duration(milliseconds: 100),
        sessionTimeout: const Duration(seconds: 5),
      );

      await Future<void>.delayed(const Duration(milliseconds: 300));

      expect(controller.outcome, LivenessOutcome.failed);
      expect(controller.errorMessage, isNotNull);
      controller.dispose();
    });
  });
}
