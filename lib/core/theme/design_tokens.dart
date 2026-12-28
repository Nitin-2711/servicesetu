import 'package:flutter/material.dart';

/// Centralized ServiceSetu design tokens.
class AppTokens {
  // Light palette
  static const lightPrimary = Color(0xff047857);
  static const deepEmerald = Color(0xff064e3b);
  static const accent = Color(0xff10b981);
  static const lightBackground = Color(0xfff7f8f6);
  static const lightSurface = Color(0xffffffff);
  static const softMint = Color(0xffe7f5ee);
  static const lightTextPrimary = Color(0xff14231c);
  static const lightTextSecondary = Color(0xff66756e);
  static const lightBorder = Color(0xffe5eae7);
  static const warning = Color(0xffd97706);
  static const error = Color(0xffdc2626);

  // Dark palette
  static const darkBackground = Color(0xff0d1411);
  static const darkSurface = Color(0xff151f1b);
  static const darkElevated = Color(0xff1d2a24);
  static const darkPrimary = Color(0xff34d399);
  static const darkTextPrimary = Color(0xfff1f5f3);
  static const darkTextSecondary = Color(0xff94a59d);
  static const darkBorder = Color(0xff26352e);

  // 8px spacing scale
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;

  // Corner radii (12–18px core scale)
  static const double radiusSm = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 18;

  // Animation timings
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 240);

  // Realistic subtle shadows
  static List<BoxShadow> shadowSm({required bool dark}) => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x080f1f18),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: Color(0x050f1f18),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ];

  static List<BoxShadow> shadowMd({required bool dark}) => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0c0f1f18),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x060f1f18),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ];
}
