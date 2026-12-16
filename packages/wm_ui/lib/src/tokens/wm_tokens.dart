import 'package:flutter/material.dart';

@immutable
class WmColors extends ThemeExtension<WmColors> {
  final Color primary;
  final Color primaryPressed;
  final Color background;
  final Color surface;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color success;
  final Color warning;
  final Color error;

  const WmColors({
    required this.primary,
    required this.primaryPressed,
    required this.background,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.success,
    required this.warning,
    required this.error,
  });

  static const light = WmColors(
    primary: Color(0xFF0E6B38),
    primaryPressed: Color(0xFF094B27),
    background: Color(0xFFF6F8F7),
    surface: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0F1714),
    textSecondary: Color(0xFF475750),
    border: Color(0xFFD5DFDA),
    success: Color(0xFF117A42),
    warning: Color(0xFF9A5800),
    error: Color(0xFFB42318),
  );

  static const dark = WmColors(
    primary: Color(0xFF34D37D),
    primaryPressed: Color(0xFF21B465),
    background: Color(0xFF0C120F),
    surface: Color(0xFF151E1A),
    textPrimary: Color(0xFFF2F6F4),
    textSecondary: Color(0xFFA2B3AC),
    border: Color(0xFF283830),
    success: Color(0xFF34D37D),
    warning: Color(0xFFF3A72B),
    error: Color(0xFFF97066),
  );

  @override
  WmColors copyWith({
    Color? primary,
    Color? primaryPressed,
    Color? background,
    Color? surface,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? success,
    Color? warning,
    Color? error,
  }) {
    return WmColors(
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
    );
  }

  @override
  WmColors lerp(ThemeExtension<WmColors>? other, double t) {
    if (other is! WmColors) return this;
    return WmColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

class WmSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double screenPadding = 20;
  static const double lg = 24;
  static const double xl = 32;
}

class WmRadius {
  static const double input = 8;
  static const double card = 12;
  static const double pill = 999;
}

class WmMotion {
  static const Duration duration = Duration(milliseconds: 200);
  static const Curve curve = Curves.easeOut;

  static Duration resolve(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }
}

class WmTypography {
  static const String fontFamily = 'Poppins';
  static const String fontPackage = 'wm_ui';

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    package: fontPackage,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );
}

ThemeData buildWmTheme(Brightness brightness) {
  final colors = brightness == Brightness.light ? WmColors.light : WmColors.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: WmTypography.fontFamily,
    scaffoldBackgroundColor: colors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
      primary: colors.primary,
      surface: colors.surface,
      error: colors.error,
    ),
    extensions: [colors],
    iconTheme: IconThemeData(size: 24, color: colors.textPrimary),
  );
}

extension WmThemeContext on BuildContext {
  WmColors get wmColors => Theme.of(this).extension<WmColors>()!;
}
