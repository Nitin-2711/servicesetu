import 'package:flutter/material.dart';

/// Centralized ServiceSetu Material 3 Expressive design tokens.
class AppTokens {
  // Exact requested palette
  static const primary = Color(0xff006b54);
  static const primaryDark = Color(0xff004d40);
  static const accent = Color(0xff10b981);
  static const mintSurface = Color(0xffdff7ed);
  static const lightBackground = Color(0xfff5f7f6);
  static const lightSurface = Color(0xffffffff);
  static const lightTextPrimary = Color(0xff12241e);
  static const lightTextSecondary = Color(0xff687c74);
  static const lightBorder = Color(0xffe4ebe7);
  static const highlight = Color(0xffc6f68d);

  static const warning = Color(0xffd97706);
  static const error = Color(0xffdc2626);

  // Dark palette
  static const darkBackground = Color(0xff0b1512);
  static const darkSurface = Color(0xff14241e);
  static const darkElevated = Color(0xff1b3028);
  static const darkPrimary = Color(0xff34d399);
  static const darkTextPrimary = Color(0xfff1f5f3);
  static const darkTextSecondary = Color(0xff94a8a0);
  static const darkBorder = Color(0xff233a31);

  // Keep aliases for existing imports
  static const lightPrimary = primary;
  static const deepEmerald = primaryDark;
  static const softMint = mintSurface;

  // Spacing scale
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;

  // 14–22px contextual corner radii
  static const double radiusSm = 12;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 22;

  // Motion timings
  static const Duration press = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 190);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration counter = Duration(milliseconds: 420);

  static List<BoxShadow> shadowSm({required bool dark}) => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x090b1a14),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x040b1a14),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ];

  static List<BoxShadow> shadowMd({required bool dark}) => dark
      ? const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x12004d40),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x060b1a14),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ];
}

/// Typed theme extension for expressive layered surfaces.
class ServiceSetuColors extends ThemeExtension<ServiceSetuColors> {
  const ServiceSetuColors({
    required this.heroStart,
    required this.heroEnd,
    required this.highlight,
    required this.mintSurface,
    required this.elevatedSurface,
  });

  final Color heroStart;
  final Color heroEnd;
  final Color highlight;
  final Color mintSurface;
  final Color elevatedSurface;

  static const light = ServiceSetuColors(
    heroStart: AppTokens.primary,
    heroEnd: AppTokens.primaryDark,
    highlight: AppTokens.highlight,
    mintSurface: AppTokens.mintSurface,
    elevatedSurface: AppTokens.lightSurface,
  );

  static const dark = ServiceSetuColors(
    heroStart: Color(0xff0d5c48),
    heroEnd: Color(0xff08382c),
    highlight: AppTokens.highlight,
    mintSurface: Color(0xff193228),
    elevatedSurface: AppTokens.darkElevated,
  );

  @override
  ServiceSetuColors copyWith({
    Color? heroStart,
    Color? heroEnd,
    Color? highlight,
    Color? mintSurface,
    Color? elevatedSurface,
  }) => ServiceSetuColors(
    heroStart: heroStart ?? this.heroStart,
    heroEnd: heroEnd ?? this.heroEnd,
    highlight: highlight ?? this.highlight,
    mintSurface: mintSurface ?? this.mintSurface,
    elevatedSurface: elevatedSurface ?? this.elevatedSurface,
  );

  @override
  ServiceSetuColors lerp(ServiceSetuColors? other, double t) {
    if (other == null) return this;
    return ServiceSetuColors(
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      mintSurface: Color.lerp(mintSurface, other.mintSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
    );
  }
}
