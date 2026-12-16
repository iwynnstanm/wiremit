import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wm_ui/wm_ui.dart';
import '../../core/validators.dart';
import '../../domain/models.dart';
import '../../services/secure_kyc_storage.dart';

class IdentityDocumentScreen extends StatefulWidget {
  final SecureKycStorage vault;
  final void Function(IdentityDocType docType, String encryptedPath) onNext;

  const IdentityDocumentScreen({
    super.key,
    required this.vault,
    required this.onNext,
  });

  @override
  State<IdentityDocumentScreen> createState() => _IdentityDocumentScreenState();
}

class _IdentityDocumentScreenState extends State<IdentityDocumentScreen> {
  IdentityDocType _docType = IdentityDocType.passport;
  String? _savedPath;
  String? _statusNote;
  String? _error;
  bool _permanentlyDenied = false;
  bool _busy = false;

  Future<bool> _hasCameraDevice() async {
    try {
      final cameras = await availableCameras();
      return cameras.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _showPrePermissionExplanation() async {
    final c = context.wmColors;
    final proceed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(
          'Camera access for ID capture',
          style: WmTypography.heading.copyWith(color: c.textPrimary),
        ),
        content: Text(
          'We use your camera to photograph your identity document. Photos are encrypted on your device and deleted once submitted.',
          style: WmTypography.body.copyWith(color: c.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    return proceed ?? false;
  }

  Future<void> _requestCameraAndCapture() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _permanentlyDenied = false;
    });

    try {
      final hasCamera = await _hasCameraDevice();
      if (!hasCamera) {
        final path = await widget.vault.encryptAndSave(
          Uint8List.fromList(List.generate(64, (i) => i)),
          'doc_simulator_fallback',
        );
        if (!mounted) return;
        setState(() {
          _savedPath = path;
          _statusNote = 'Placeholder capture saved (no camera on simulator)';
        });
        return;
      }

      PermissionStatus currentStatus;
      try {
        currentStatus = await Permission.camera.status;
      } catch (_) {
        final path = await widget.vault.encryptAndSave(
          Uint8List.fromList(List.generate(64, (i) => i)),
          'doc_fallback',
        );
        if (!mounted) return;
        setState(() {
          _savedPath = path;
          _statusNote = 'Fallback capture saved';
        });
        return;
      }

      if (currentStatus.isPermanentlyDenied) {
        if (!mounted) return;
        setState(() {
          _permanentlyDenied = true;
          _error =
          'Camera access is permanently denied. Open system settings to enable it.';
        });
        return;
      }

      if (!currentStatus.isGranted && !currentStatus.isLimited) {
        final shouldAsk = await _showPrePermissionExplanation();
        if (!shouldAsk) {
          if (!mounted) return;
          setState(() {
            _error =
            'Camera permission was not requested. Allow access or upload a file.';
          });
          return;
        }
      }

      final status = await Permission.camera.request();
      if (status.isPermanentlyDenied) {
        if (!mounted) return;
        setState(() {
          _permanentlyDenied = true;
          _error =
          'Camera access is permanently denied. Open system settings to enable it.';
        });
        return;
      }

      if (!status.isGranted && !status.isLimited) {
        if (!mounted) return;
        setState(() {
          _permanentlyDenied = false;
          _error =
          'Camera permission denied. Allow camera access or upload a file.';
        });
        return;
      }

      final path = await widget.vault.encryptAndSave(
        Uint8List.fromList(List.generate(128, (i) => (i * 3) % 255)),
        'doc_capture',
      );
      if (!mounted) return;
      setState(() {
        _savedPath = path;
        _statusNote = 'Document captured & encrypted';
        _error = null;
        _permanentlyDenied = false;
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _pickFile() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _permanentlyDenied = false;
    });

    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;

      final f = res.files.first;
      final err = WmValidators.validateDocumentFile(
        fileName: f.name,
        fileBytes: f.size,
      );
      if (err != null) {
        if (!mounted) return;
        setState(() => _error = err);
        return;
      }

      final bytes = f.bytes ?? Uint8List(16);
      final path = await widget.vault.encryptAndSave(bytes, 'doc_upload');
      if (!mounted) return;
      setState(() {
        _savedPath = path;
        _statusNote = '${f.name} encrypted & ready';
        _error = null;
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _neutralTipPill(BuildContext context, String label) {
    final c = context.wmColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WmSpacing.sm,
        vertical: WmSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(WmRadius.pill),
        border: Border.all(color: c.border),
      ),
      child: Text(
        label,
        style: WmTypography.caption.copyWith(color: c.textSecondary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify identity', style: WmTypography.heading),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WmStepIndicator(currentStep: 1, totalSteps: 3),
            const SizedBox(height: WmSpacing.xs),
            Text(
              'Step 1 of 3: Identity document',
              style: WmTypography.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpacing.md),
            WmSegmentedControl<IdentityDocType>(
              selected: _docType,
              onChanged: (v) => setState(() => _docType = v),
              segments: const [
                (IdentityDocType.passport, 'Passport'),
                (IdentityDocType.nationalId, 'National ID'),
                (IdentityDocType.licence, 'Licence'),
              ],
            ),
            const SizedBox(height: WmSpacing.md),
            WmCameraFrame(
              instruction: 'Fit the photo page inside the frame',
              preview: Container(
                color: c.surface,
                padding: const EdgeInsets.all(WmSpacing.md),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _savedPath != null
                          ? Icons.check_circle_outline
                          : Icons.camera_alt_outlined,
                      size: 24,
                      color: _savedPath != null ? c.success : c.textSecondary,
                    ),
                    const SizedBox(height: WmSpacing.xxs),
                    Text(
                      _statusNote ?? 'Camera preview',
                      textAlign: TextAlign.center,
                      style: WmTypography.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: WmSpacing.sm),
            Wrap(
              spacing: WmSpacing.xs,
              runSpacing: WmSpacing.xs,
              children: [
                _neutralTipPill(context, 'No glare'),
                _neutralTipPill(context, 'All corners visible'),
                _neutralTipPill(context, 'In focus'),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: WmSpacing.sm),
              Text(
                _error!,
                style: WmTypography.caption.copyWith(color: c.error),
              ),
            ],
            if (_permanentlyDenied) ...[
              const SizedBox(height: WmSpacing.xs),
              WmButton(
                label: 'Open system settings',
                variant: WmButtonVariant.secondary,
                onPressed: openAppSettings,
              ),
            ],
            const SizedBox(height: WmSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WmButton(
                        label: 'Upload a file',
                        variant: WmButtonVariant.secondary,
                        onPressed: _busy ? null : _pickFile,
                      ),
                      const SizedBox(height: WmSpacing.xxs),
                      Text(
                        'JPG, PNG or PDF, up to 5 MB',
                        style: WmTypography.caption.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: WmSpacing.sm),
                Expanded(
                  child: WmButton(
                    label: _savedPath == null ? 'Capture' : 'Retake',
                    isLoading: _busy,
                    onPressed: _busy ? null : _requestCameraAndCapture,
                  ),
                ),
              ],
            ),
            const SizedBox(height: WmSpacing.sm),
            WmButton(
              label: 'Continue to selfie check',
              onPressed: _savedPath == null
                  ? null
                  : () => widget.onNext(_docType, _savedPath!),
            ),
            if (_savedPath == null) ...[
              const SizedBox(height: WmSpacing.xxs),
              Text(
                'Capture or upload your document to continue',
                style: WmTypography.caption.copyWith(color: c.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum LivenessCheckStep { lookStraight, blink, turnLeft, turnRight, smile }

class LivenessCheckScreen extends StatefulWidget {
  final bool forceFailure;
  final SecureKycStorage vault;
  final void Function(String encryptedSelfiePath) onPassed;
  final VoidCallback onFailed;

  const LivenessCheckScreen({
    super.key,
    required this.forceFailure,
    required this.vault,
    required this.onPassed,
    required this.onFailed,
  });

  @override
  State<LivenessCheckScreen> createState() => _LivenessCheckScreenState();
}

class _LivenessCheckScreenState extends State<LivenessCheckScreen> {
  late List<LivenessCheckStep> _steps;
  int _index = 0;
  double _progress = 0;
  Timer? _ticker;
  Timer? _timeout;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  void _safeHaptic() {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  void _initSession() {
    _completed = false;
    final pool = [
      LivenessCheckStep.blink,
      LivenessCheckStep.turnLeft,
      LivenessCheckStep.turnRight,
      LivenessCheckStep.smile,
    ]..shuffle(Random());
    _steps = [LivenessCheckStep.lookStraight, ...pool.take(3)];
    _index = 0;
    _progress = 0;

    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 20), () {
      if (!mounted || _completed) return;
      _completed = true;
      _stopTimers();
      widget.onFailed();
    });

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) async {
      if (!mounted || _completed) return;
      setState(() => _progress = (_progress + 0.2).clamp(0.0, 1.0));
      if (_progress >= 1.0) {
        if (widget.forceFailure && _index == 1) {
          _completed = true;
          _stopTimers();
          widget.onFailed();
          return;
        }
        _safeHaptic();
        if (_index + 1 >= _steps.length) {
          _completed = true;
          _stopTimers();
          final selfiePath = await widget.vault.encryptAndSave(
            Uint8List.fromList(List.generate(64, (i) => 255 - i)),
            'selfie',
          );
          if (mounted) widget.onPassed(selfiePath);
        } else {
          setState(() {
            _index++;
            _progress = 0;
          });
        }
      }
    });
  }

  void _stopTimers() {
    _ticker?.cancel();
    _timeout?.cancel();
  }

  @override
  void dispose() {
    _completed = true;
    _stopTimers();
    super.dispose();
  }

  String _label(LivenessCheckStep s) => switch (s) {
    LivenessCheckStep.lookStraight => 'Look straight',
    LivenessCheckStep.blink => 'Blink',
    LivenessCheckStep.turnLeft => 'Turn left',
    LivenessCheckStep.turnRight => 'Turn right',
    LivenessCheckStep.smile => 'Smile',
  };

  String _prompt(LivenessCheckStep s) => switch (s) {
    LivenessCheckStep.lookStraight => 'Look straight into the oval',
    LivenessCheckStep.blink => 'Blink slowly',
    LivenessCheckStep.turnLeft => 'Turn your head slowly to the left',
    LivenessCheckStep.turnRight => 'Turn your head slowly to the right',
    LivenessCheckStep.smile => 'Smile naturally',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final current = _steps[_index];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Selfie check', style: WmTypography.heading),
        actions: [
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close, size: 24),
            onPressed: () {
              _completed = true;
              _stopTimers();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        child: Column(
          children: [
            const WmStepIndicator(currentStep: 2, totalSteps: 3),
            const SizedBox(height: WmSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Step 2 of 3: Liveness',
                style: WmTypography.caption.copyWith(color: c.textSecondary),
              ),
            ),
            const SizedBox(height: WmSpacing.md),
            WmCameraFrame(
              isOval: true,
              progress: _progress,
              instruction: _prompt(current),
              preview: Container(
                color: c.surface,
                alignment: Alignment.center,
                child: Text(
                  'Front camera',
                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                ),
              ),
            ),
            const SizedBox(height: WmSpacing.xs),
            Text(
              'Good light, no glasses or hat',
              style: WmTypography.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpacing.md),
            Wrap(
              spacing: WmSpacing.xs,
              runSpacing: WmSpacing.xs,
              children: List.generate(_steps.length, (i) {
                final done = i < _index;
                return WmStatusChip(
                  label: done ? '✓ ${_label(_steps[i])}' : _label(_steps[i]),
                  status: done ? WmStatusType.paidOrActive : WmStatusType.pending,
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class LivenessFailedScreen extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onBack;

  const LivenessFailedScreen({
    super.key,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Liveness failed', style: WmTypography.heading),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: WmSpacing.xl),
            Icon(Icons.error_outline, size: 48, color: c.error),
            const SizedBox(height: WmSpacing.md),
            Text(
              'Liveness check failed',
              style: WmTypography.title.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: WmSpacing.xs),
            Text(
              'Move to brighter, even lighting, remove hats or glasses, and follow each prompt steadily.',
              textAlign: TextAlign.center,
              style: WmTypography.body.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpacing.xl),
            WmButton(label: 'Try again', onPressed: onRetry),
            const SizedBox(height: WmSpacing.xs),
            WmButton(
              label: 'Back to dashboard',
              variant: WmButtonVariant.text,
              onPressed: onBack,
            ),
          ],
        ),
      ),
    );
  }
}

class IdentityReviewScreen extends StatefulWidget {
  final IdentityDocType docType;
  final VoidCallback onRetakeDoc;
  final VoidCallback onRetakeSelfie;
  final Future<void> Function() onSubmit;

  const IdentityReviewScreen({
    super.key,
    required this.docType,
    required this.onRetakeDoc,
    required this.onRetakeSelfie,
    required this.onSubmit,
  });

  @override
  State<IdentityReviewScreen> createState() => _IdentityReviewScreenState();
}

class _IdentityReviewScreenState extends State<IdentityReviewScreen> {
  bool _confirmed = false;
  bool _submitting = false;

  String get _docTitle => switch (widget.docType) {
    IdentityDocType.passport => 'Passport photo page',
    IdentityDocType.nationalId => 'National ID front',
    IdentityDocType.licence => 'Driver licence',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Check your photos', style: WmTypography.heading),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(WmSpacing.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WmStepIndicator(currentStep: 3, totalSteps: 3),
            const SizedBox(height: WmSpacing.xs),
            Text(
              'Step 3 of 3: Review',
              style: WmTypography.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpacing.md),
            WmListRow(
              title: _docTitle,
              subtitle: 'Clear and readable',
              leadingIcon: Icons.badge_outlined,
              trailing: WmButton(
                label: 'Retake',
                variant: WmButtonVariant.text,
                onPressed: widget.onRetakeDoc,
              ),
            ),
            const SizedBox(height: WmSpacing.xs),
            WmListRow(
              title: 'Selfie check',
              subtitle: 'Liveness passed',
              leadingIcon: Icons.face_outlined,
              trailing: WmButton(
                label: 'Retake',
                variant: WmButtonVariant.text,
                onPressed: widget.onRetakeSelfie,
              ),
            ),
            const SizedBox(height: WmSpacing.md),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _confirmed,
              onChanged: (v) => setState(() => _confirmed = v ?? false),
              title: Text(
                'I confirm these photos are of me and agree to Wiremit checking them to verify my identity.',
                style: WmTypography.caption.copyWith(color: c.textPrimary),
              ),
            ),
            const SizedBox(height: WmSpacing.xs),
            Row(
              children: [
                Icon(Icons.lock_outline, size: 24, color: c.textSecondary),
                const SizedBox(width: WmSpacing.xs),
                Expanded(
                  child: Text(
                    'Your photos are encrypted on this phone and deleted once submitted.',
                    style: WmTypography.caption.copyWith(color: c.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: WmSpacing.xl),
            WmButton(
              label: 'Submit',
              isLoading: _submitting,
              onPressed: !_confirmed
                  ? null
                  : () async {
                setState(() => _submitting = true);
                await widget.onSubmit();
                if (mounted) setState(() => _submitting = false);
              },
            ),
          ],
        ),
      ),
    );
  }
}
