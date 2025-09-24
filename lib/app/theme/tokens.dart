import 'package:flutter/material.dart';

/// Raw palette - the ONLY file with colour literals (playbook UI-28, UI-120).
/// Components use the semantic roles in [EcoxColors], never these directly.
/// Contrast of every pair: `python -I MD/assets/contrast.py lib/app/theme/tokens.dart`.
/// Roles and "never for" notes: MD/design_system.md.
abstract final class Palette {
  // Light - warm paper greys (detector housing), ink text.
  static const lightPage = Color(0xFFF2F1ED);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSunken = Color(0xFFE8E6E0);
  static const lightLine = Color(0xFFD9D6CE);
  static const lightLineStrong = Color(0xFF7F7C74);
  static const lightInk = Color(0xFF1B1B19);
  static const lightInkMuted = Color(0xFF57554F);
  static const lightAction = Color(0xFF1E4E7A);
  static const lightOnAction = Color(0xFFFFFFFF);
  static const lightWarningMark = Color(0xFFB86E00);
  static const lightWarningInk = Color(0xFF8A5200);
  static const lightDangerMark = Color(0xFFC62828);
  static const lightDangerInk = Color(0xFFB0221B);

  // Dark - neutral charcoal (UI-19: dark themes stay neutral, no navy).
  static const darkPage = Color(0xFF141414);
  static const darkSurface = Color(0xFF1E1E1F);
  static const darkSunken = Color(0xFF29292B);
  static const darkLine = Color(0xFF38383B);
  static const darkLineStrong = Color(0xFF8E8E93);
  static const darkInk = Color(0xFFECECEA);
  static const darkInkMuted = Color(0xFFA9A9A6);
  static const darkAction = Color(0xFF9DC1E8);
  static const darkOnAction = Color(0xFF10263B);
  static const darkWarningMark = Color(0xFFE9A23B);
  static const darkWarningInk = Color(0xFFF0B45E);
  static const darkDangerMark = Color(0xFFFF6B5F);
  static const darkDangerInk = Color(0xFFFF8F86);
}

/// Semantic colour roles, read with `context.colors`.
@immutable
class EcoxColors extends ThemeExtension<EcoxColors> {
  const EcoxColors({
    required this.page,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.inkMuted,
    required this.action,
    required this.onAction,
    required this.warningMark,
    required this.warningInk,
    required this.dangerMark,
    required this.dangerInk,
  });

  final Color page, surface, sunken, line, lineStrong, ink, inkMuted, action, onAction;
  final Color warningMark, warningInk, dangerMark, dangerInk;

  static const light = EcoxColors(
    page: Palette.lightPage,
    surface: Palette.lightSurface,
    sunken: Palette.lightSunken,
    line: Palette.lightLine,
    lineStrong: Palette.lightLineStrong,
    ink: Palette.lightInk,
    inkMuted: Palette.lightInkMuted,
    action: Palette.lightAction,
    onAction: Palette.lightOnAction,
    warningMark: Palette.lightWarningMark,
    warningInk: Palette.lightWarningInk,
    dangerMark: Palette.lightDangerMark,
    dangerInk: Palette.lightDangerInk,
  );

  static const dark = EcoxColors(
    page: Palette.darkPage,
    surface: Palette.darkSurface,
    sunken: Palette.darkSunken,
    line: Palette.darkLine,
    lineStrong: Palette.darkLineStrong,
    ink: Palette.darkInk,
    inkMuted: Palette.darkInkMuted,
    action: Palette.darkAction,
    onAction: Palette.darkOnAction,
    warningMark: Palette.darkWarningMark,
    warningInk: Palette.darkWarningInk,
    dangerMark: Palette.darkDangerMark,
    dangerInk: Palette.darkDangerInk,
  );

  @override
  EcoxColors copyWith() => this;

  @override
  EcoxColors lerp(ThemeExtension<EcoxColors>? other, double t) => t < 0.5 ? this : (other as EcoxColors? ?? this);
}

/// Spacing scale (UI-46), radius (UI-45: precision tool, small radii), motion (UI-68).
abstract final class Space {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0;
}

abstract final class Radii {
  static const sm = 4.0, md = 6.0;
}

abstract final class Motion {
  static const quick = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 220);
  static const easeOut = Cubic(0.2, 0, 0, 1);
}

/// 48 dp minimum touch target on Android (UI-73).
const double minTouchTarget = 48;

extension EcoxThemeContext on BuildContext {
  EcoxColors get colors => Theme.of(this).extension<EcoxColors>()!;
}
