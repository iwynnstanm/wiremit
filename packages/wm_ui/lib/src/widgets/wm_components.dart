import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../tokens/wm_tokens.dart';

enum WmButtonVariant { primary, secondary, text }

class WmButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final WmButtonVariant variant;
  final bool isLoading;
  final IconData? leadingIcon;

  const WmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = WmButtonVariant.primary,
    this.isLoading = false,
    this.leadingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final effectiveCallback = isLoading ? null : onPressed;

    Widget child = isLoading
        ? SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: variant == WmButtonVariant.primary ? Colors.white : c.primary,
      ),
    )
        : Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, size: 20),
          const SizedBox(width: WmSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            style: WmTypography.button,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    switch (variant) {
      case WmButtonVariant.primary:
        final disabledFg = Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF94A39D)
            : const Color(0xFF52635B);
        final disabledBg = Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1F2B25)
            : const Color(0xFFE3EAE6);
        return SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: effectiveCallback,
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) return disabledBg;
                if (states.contains(WidgetState.pressed)) return c.primaryPressed;
                return c.primary;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) return disabledFg;
                return Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF071A10)
                    : Colors.white;
              }),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WmRadius.pill),
                ),
              ),
            ),
            child: child,
          ),
        );
      case WmButtonVariant.secondary:
        return SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: effectiveCallback,
            style: OutlinedButton.styleFrom(
              foregroundColor: c.textPrimary,
              side: BorderSide(color: c.border, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(WmRadius.pill),
              ),
            ),
            child: child,
          ),
        );
      case WmButtonVariant.text:
        return ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: TextButton(
            onPressed: effectiveCallback,
            style: TextButton.styleFrom(foregroundColor: c.primary),
            child: child,
          ),
        );
    }
  }
}

/// Platform-aware Wallet button adhering to Apple Wallet & Google Wallet guidelines
class WmWalletButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool? forceAppleStyle;

  const WmWalletButton({
    super.key,
    required this.onPressed,
    this.forceAppleStyle,
  });

  bool get _isApple {
    if (forceAppleStyle != null) return forceAppleStyle!;
    if (kIsWeb) return false;
    return Platform.isIOS || Platform.isMacOS;
  }

  @override
  Widget build(BuildContext context) {
    final label = _isApple ? 'Add to Apple Wallet' : 'Add to Google Wallet';
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            side: _isApple
                ? BorderSide.none
                : const BorderSide(color: Color(0xFF3A3A3C), width: 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_isApple ? 12 : WmRadius.pill),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isApple
                    ? Icons.account_balance_wallet_rounded
                    : Icons.wallet_rounded,
                size: 22,
                color: Colors.white,
              ),
              const SizedBox(width: WmSpacing.xs),
              Text(
                label,
                style: WmTypography.button.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WmAmountDisplay extends StatelessWidget {
  final String formattedAmount;
  final bool isHidden;
  final TextStyle? style;

  const WmAmountDisplay({
    super.key,
    required this.formattedAmount,
    this.isHidden = false,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final effectiveStyle = (style ?? WmTypography.display).copyWith(
      color: c.textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Semantics(
      label: isHidden ? 'Balance hidden' : 'Balance $formattedAmount',
      child: Text(
        isHidden ? '••••••' : formattedAmount,
        style: effectiveStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

enum WmStatusType { pending, paidOrActive, failed, cancelled }

class WmStatusChip extends StatelessWidget {
  final String label;
  final WmStatusType status;

  const WmStatusChip({
    super.key,
    required this.label,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final Color tone = switch (status) {
      WmStatusType.pending => c.warning,
      WmStatusType.paidOrActive => c.success,
      WmStatusType.failed => c.error,
      WmStatusType.cancelled => c.textSecondary,
    };

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: WmSpacing.sm,
          vertical: WmSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(WmRadius.pill),
          border: Border.all(color: tone.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: WmTypography.caption.copyWith(
            color: tone,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class WmCardTile extends StatelessWidget {
  final String maskedNumber;
  final String cardHolder;
  final String expiry;
  final bool revealed;
  final String? fullNumber;
  final String? cvv;
  final Widget? trailingBadge;

  const WmCardTile({
    super.key,
    required this.maskedNumber,
    required this.cardHolder,
    required this.expiry,
    this.revealed = false,
    this.fullNumber,
    this.cvv,
    this.trailingBadge,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Container(
      padding: const EdgeInsets.all(WmSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF111815), Color(0xFF1C2B24)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(WmRadius.card),
        border: Border.all(color: c.primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: WmSpacing.xs),
                  Text(
                    'Wiremit Visa',
                    style: WmTypography.heading.copyWith(color: Colors.white),
                  ),
                ],
              ),
              if (trailingBadge != null) trailingBadge!,
            ],
          ),
          const SizedBox(height: WmSpacing.lg),
          Text(
            revealed && fullNumber != null ? fullNumber! : maskedNumber,
            style: WmTypography.title.copyWith(
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: WmSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  cardHolder.toUpperCase(),
                  style: WmTypography.body.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    letterSpacing: 0.6,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                revealed && cvv != null ? 'EXP $expiry  •  CVV $cvv' : 'EXP $expiry',
                style: WmTypography.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class WmListRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? trailingText;
  final Widget? trailing;
  final IconData leadingIcon;
  final VoidCallback? onTap;

  const WmListRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leadingIcon,
    this.trailingText,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(WmRadius.card),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: WmSpacing.xs),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(WmRadius.pill),
                ),
                child: Icon(leadingIcon, color: c.primary, size: 20),
              ),
              const SizedBox(width: WmSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: WmTypography.body.copyWith(color: c.textPrimary),
                    ),
                    Text(
                      subtitle,
                      style: WmTypography.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              if (trailingText != null)
                Text(
                  trailingText!,
                  style: WmTypography.body.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

class WmSegmentedControl<T> extends StatelessWidget {
  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const WmSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Container(
      padding: const EdgeInsets.all(WmSpacing.xxs),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(WmRadius.pill),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: segments.map((seg) {
          final isSelected = seg.$1 == selected;
          return Expanded(
            child: Semantics(
              selected: isSelected,
              button: true,
              child: InkWell(
                onTap: () => onChanged(seg.$1),
                borderRadius: BorderRadius.circular(WmRadius.pill),
                child: AnimatedContainer(
                  duration: WmMotion.resolve(context),
                  curve: WmMotion.curve,
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: WmSpacing.xs),
                  decoration: BoxDecoration(
                    color: isSelected ? c.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(WmRadius.pill),
                  ),
                  child: Text(
                    seg.$2,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WmTypography.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? (Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF071A10)
                          : Colors.white)
                          : c.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class WmCodeInput extends StatefulWidget {
  final int length;
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final String? errorText;

  const WmCodeInput({
    super.key,
    this.length = 6,
    required this.onCompleted,
    this.onChanged,
    this.errorText,
  });

  @override
  State<WmCodeInput> createState() => _WmCodeInputState();
}

class _WmCodeInputState extends State<WmCodeInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final text = _controller.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'One-time verification code',
          style: WmTypography.caption.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: WmSpacing.xs),
        GestureDetector(
          onTap: () => _focusNode.requestFocus(),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: 0.01,
                child: TextField(
                  key: const Key('otp_hidden_input'),
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  maxLength: widget.length,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(counterText: ''),
                  onChanged: (val) {
                    setState(() {});
                    widget.onChanged?.call(val);
                    if (val.length == widget.length) {
                      widget.onCompleted(val);
                    }
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(widget.length, (i) {
                  final char = i < text.length ? text[i] : '';
                  final isFocused = _focusNode.hasFocus && i == text.length;
                  return Expanded(
                    child: Container(
                      height: 52,
                      margin: EdgeInsets.only(
                        right: i == widget.length - 1 ? 0 : WmSpacing.xs,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(WmRadius.input),
                        border: Border.all(
                          color: widget.errorText != null
                              ? c.error
                              : (isFocused ? c.primary : c.border),
                          width: isFocused ? 2 : 1.5,
                        ),
                      ),
                      child: Text(
                        char,
                        style: WmTypography.title.copyWith(
                          color: c.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: WmSpacing.xxs),
          Text(
            widget.errorText!,
            style: WmTypography.caption.copyWith(color: c.error),
          ),
        ],
      ],
    );
  }
}

class WmCameraFrame extends StatelessWidget {
  final Widget preview;
  final bool isOval;
  final double progress;
  final String instruction;

  const WmCameraFrame({
    super.key,
    required this.preview,
    this.isOval = false,
    this.progress = 0,
    required this.instruction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: isOval ? 1 : 1.45,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(isOval ? 999 : WmRadius.card),
                child: preview,
              ),
              if (isOval)
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 5,
                    backgroundColor: c.border,
                    color: c.primary,
                  ),
                )
              else
                Container(
                  margin: const EdgeInsets.all(WmSpacing.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(WmRadius.card),
                    border: Border.all(color: c.primary, width: 2.5),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: WmSpacing.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            instruction,
            textAlign: TextAlign.center,
            style: WmTypography.body.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class WmStepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const WmStepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    return Semantics(
      label: 'Step $currentStep of $totalSteps',
      child: Row(
        children: List.generate(totalSteps, (index) {
          final active = index < currentStep;
          return Expanded(
            child: AnimatedContainer(
              duration: WmMotion.resolve(context),
              curve: WmMotion.curve,
              height: 4,
              margin: EdgeInsets.only(
                right: index == totalSteps - 1 ? 0 : WmSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: active ? c.primary : c.border,
                borderRadius: BorderRadius.circular(WmRadius.pill),
              ),
            ),
          );
        }),
      ),
    );
  }
}
