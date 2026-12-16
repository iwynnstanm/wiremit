import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

enum LivenessPrompt { lookStraight, blink, turnLeft, turnRight, smile }

enum LivenessOutcome { running, passed, timedOut, failed }

class LivenessSequenceController extends ChangeNotifier {
  final List<LivenessPrompt> prompts;
  final bool forceFailure;
  final Duration stepDuration;
  final Duration sessionTimeout;
  final VoidCallback? onStepPassed;

  int _currentIndex = 0;
  double _stepProgress = 0.0;
  LivenessOutcome _outcome = LivenessOutcome.running;
  String? _errorMessage;
  Timer? _tickTimer;
  Timer? _timeoutTimer;
  bool _disposed = false;

  LivenessSequenceController({
    List<LivenessPrompt>? customPrompts,
    this.forceFailure = false,
    this.stepDuration = const Duration(seconds: 1),
    this.sessionTimeout = const Duration(seconds: 20),
    this.onStepPassed,
  }) : prompts = customPrompts ?? _buildRandomSequence() {
    _start();
  }

  static List<LivenessPrompt> _buildRandomSequence() {
    final pool = [
      LivenessPrompt.blink,
      LivenessPrompt.turnLeft,
      LivenessPrompt.turnRight,
      LivenessPrompt.smile,
    ]..shuffle(Random());
    return [LivenessPrompt.lookStraight, ...pool.take(3)];
  }

  int get currentIndex => _currentIndex;
  double get stepProgress => _stepProgress;
  double get overallProgress =>
      ((_currentIndex + _stepProgress) / prompts.length).clamp(0.0, 1.0);
  LivenessOutcome get outcome => _outcome;
  String? get errorMessage => _errorMessage;
  LivenessPrompt get currentPrompt => prompts[_currentIndex];

  void _start() {
    _stop();
    _timeoutTimer = Timer(sessionTimeout, () {
      if (_disposed || _outcome != LivenessOutcome.running) return;
      _outcome = LivenessOutcome.timedOut;
      _errorMessage = 'Liveness check timed out. Try again in steady lighting.';
      _stop();
      notifyListeners();
    });

    const tickInterval = Duration(milliseconds: 100);
    final increment =
        tickInterval.inMilliseconds / stepDuration.inMilliseconds;

    _tickTimer = Timer.periodic(tickInterval, (_) {
      if (_disposed || _outcome != LivenessOutcome.running) return;
      _stepProgress = (_stepProgress + increment).clamp(0.0, 1.0);
      if (_stepProgress >= 1.0) {
        _completeStep();
      } else {
        notifyListeners();
      }
    });
  }

  void _completeStep() {
    if (forceFailure && _currentIndex == 1) {
      _outcome = LivenessOutcome.failed;
      _errorMessage =
      'Could not verify head movement. Remove glasses/hats and try again.';
      _stop();
      notifyListeners();
      return;
    }

    onStepPassed?.call();

    if (_currentIndex + 1 >= prompts.length) {
      _stepProgress = 1.0;
      _outcome = LivenessOutcome.passed;
      _errorMessage = null;
      _stop();
    } else {
      _currentIndex++;
      _stepProgress = 0.0;
    }
    notifyListeners();
  }

  void retry() {
    _currentIndex = 0;
    _stepProgress = 0.0;
    _outcome = LivenessOutcome.running;
    _errorMessage = null;
    _start();
    notifyListeners();
  }

  void _stop() {
    _tickTimer?.cancel();
    _timeoutTimer?.cancel();
    _tickTimer = null;
    _timeoutTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stop();
    super.dispose();
  }
}
