import 'package:flutter/material.dart';

/// Centralized Royal Indigo · Lavender · Ivory · Peach design tokens.
class AppTokens {
  // Light theme palette
  static const lightBackground = Color(0xfff7f7fc);
  static const lightSurface = Color(0xffffffff);
  static const lightElevated = Color(0xffefedff);
  static const lightPrimary = Color(0xff6246e5);
  static const lightSecondary = Color(0xff8974f8);
  static const lightAccent = Color(0xffffb98a);
  static const lightTextPrimary = Color(0xff19182b);
  static const lightTextSecondary = Color(0xff646479);
  static const lightBorder = Color(0xffe8e7f0);
  static const lightSuccess = Color(0xff16856a);
  static const lightError = Color(0xffd63c55);

  // Dark theme palette
  static const darkBackground = Color(0xff0d0e16);
  static const darkSurface = Color(0xff191b29);
  static const darkElevated = Color(0xff232638);
  static const darkPrimary = Color(0xffad9bff);
  static const darkSecondary = Color(0xff8b74f5);
  static const darkAccent = Color(0xffffc29b);
  static const darkTextPrimary = Color(0xfff3f2fa);
  static const darkTextSecondary = Color(0xffabafc5);
  static const darkBorder = Color(0xff303347);
  static const darkSuccess = Color(0xff52d6aa);
  static const darkError = Color(0xffff8497);

  // Semantic aliases
  static const primary = lightPrimary;
  static const primaryDark = Color(0xff4631b3);
  static const accent = lightAccent;
  static const highlight = lightAccent;
  static const warning = Color(0xffd97706);
  static const error = lightError;
  static const success = lightSuccess;
  static const mintSurface = lightElevated;
  static const softMint = lightElevated;

  // Spacing scale (4, 8, 12, 16, 20, 24, 32, 48)
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;

  // Contextual corner radii
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 22;

  // Centralized motion tokens
  static const Duration press = Duration(milliseconds: 120);
  static const Duration hover = Duration(milliseconds: 150);
  static const Duration fast = Duration(milliseconds: 190);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration page = Duration(milliseconds: 280);
  static const Duration sheet = Duration(milliseconds: 320);
  static const Duration theme = Duration(milliseconds: 340);
  static const Duration counter = Duration(milliseconds: 420);

  // Tabular figures for crisp financial alignment
  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static List<BoxShadow> shadowSm({required bool dark}) => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0a19182b),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x0519182b),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ];

  static List<BoxShadow> shadowMd({required bool dark}) => dark
      ? const [
          BoxShadow(
            color: Color(0x52000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x186246e5),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x0819182b),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ];
}

/// Semantic ThemeExtension for layered surfaces, mesh gradients, and glass UI.
class ServiceSetuColors extends ThemeExtension<ServiceSetuColors> {
  const ServiceSetuColors({
    required this.heroStart,
    required this.heroMid,
    required this.heroEnd,
    required this.peach,
    required this.lavenderSurface,
    required this.elevatedSurface,
    required this.success,
    required this.warning,
    required this.glassFill,
    required this.glassBorder,
  });

  final Color heroStart;
  final Color heroMid;
  final Color heroEnd;
  final Color peach;
  final Color lavenderSurface;
  final Color elevatedSurface;
  final Color success;
  final Color warning;
  final Color glassFill;
  final Color glassBorder;

  Color get highlight => peach;
  Color get mintSurface => lavenderSurface;

  static const light = ServiceSetuColors(
    heroStart: Color(0xff5237d6),
    heroMid: Color(0xff6b52eb),
    heroEnd: Color(0xff8e78ff),
    peach: AppTokens.lightAccent,
    lavenderSurface: AppTokens.lightElevated,
    elevatedSurface: AppTokens.lightElevated,
    success: AppTokens.lightSuccess,
    warning: Color(0xffb45309),
    glassFill: Color(0xccffffff),
    glassBorder: Color(0x99e8e7f0),
  );

  static const dark = ServiceSetuColors(
    heroStart: Color(0xff30236e),
    heroMid: Color(0xff47349e),
    heroEnd: Color(0xff6a52d4),
    peach: AppTokens.darkAccent,
    lavenderSurface: AppTokens.darkElevated,
    elevatedSurface: AppTokens.darkElevated,
    success: AppTokens.darkSuccess,
    warning: Color(0xfffbbf24),
    glassFill: Color(0xbf191b29),
    glassBorder: Color(0x99303347),
  );

  @override
  ServiceSetuColors copyWith({
    Color? heroStart,
    Color? heroMid,
    Color? heroEnd,
    Color? peach,
    Color? lavenderSurface,
    Color? elevatedSurface,
    Color? success,
    Color? warning,
    Color? glassFill,
    Color? glassBorder,
  }) => ServiceSetuColors(
    heroStart: heroStart ?? this.heroStart,
    heroMid: heroMid ?? this.heroMid,
    heroEnd: heroEnd ?? this.heroEnd,
    peach: peach ?? this.peach,
    lavenderSurface: lavenderSurface ?? this.lavenderSurface,
    elevatedSurface: elevatedSurface ?? this.elevatedSurface,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    glassFill: glassFill ?? this.glassFill,
    glassBorder: glassBorder ?? this.glassBorder,
  );

  @override
  ServiceSetuColors lerp(ServiceSetuColors? other, double t) {
    if (other == null) return this;
    return ServiceSetuColors(
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroMid: Color.lerp(heroMid, other.heroMid, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      peach: Color.lerp(peach, other.peach, t)!,
      lavenderSurface: Color.lerp(lavenderSurface, other.lavenderSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
    );
  }
}

extension ServiceSetuThemeX on BuildContext {
  ServiceSetuColors get ssColors =>
      Theme.of(this).extension<ServiceSetuColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? ServiceSetuColors.dark
          : ServiceSetuColors.light);
}
