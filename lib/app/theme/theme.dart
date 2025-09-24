import 'package:flutter/material.dart';

import 'tokens.dart';

/// Named text styles (playbook UI-118). Every Text uses one of these.
/// Inter for words; IBM Plex Mono with tabular figures for every number,
/// time and id (DEC-009), so live values do not jiggle.
abstract final class TextStyles {
  static const _inter = 'Inter';
  static const _mono = 'IBMPlexMono';
  static const _tabular = [FontFeature.tabularFigures()];

  static const title1 = TextStyle(fontFamily: _inter, fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w600);
  static const title2 = TextStyle(fontFamily: _inter, fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w600);
  static const body1 = TextStyle(fontFamily: _inter, fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w400);
  static const body2 = TextStyle(fontFamily: _inter, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400);
  static const label1 = TextStyle(fontFamily: _inter, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w500);
  static const caption1 = TextStyle(fontFamily: _inter, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400);

  /// The one big moment: the current reading on the device screen.
  static const readout = TextStyle(
      fontFamily: _mono, fontSize: 64, height: 1.0, fontWeight: FontWeight.w500, fontFeatures: _tabular);
  static const readoutUnit = TextStyle(fontFamily: _mono, fontSize: 20, height: 1.2, fontWeight: FontWeight.w400);
  static const number1 = TextStyle(
      fontFamily: _mono, fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w500, fontFeatures: _tabular);
  static const number2 = TextStyle(
      fontFamily: _mono, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400, fontFeatures: _tabular);
  static const number3 = TextStyle(
      fontFamily: _mono, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400, fontFeatures: _tabular);
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? EcoxColors.light : EcoxColors.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.action,
    onPrimary: c.onAction,
    secondary: c.action,
    onSecondary: c.onAction,
    error: c.dangerInk,
    onError: c.surface,
    surface: c.surface,
    onSurface: c.ink,
    onSurfaceVariant: c.inkMuted,
    outline: c.lineStrong,
    outlineVariant: c.line,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.sunken,
    surfaceContainerHighest: c.sunken,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.page,
    fontFamily: 'Inter',
    extensions: [c],
    textTheme: TextTheme(
      titleLarge: TextStyles.title1.copyWith(color: c.ink),
      titleMedium: TextStyles.title2.copyWith(color: c.ink),
      bodyLarge: TextStyles.body1.copyWith(color: c.ink),
      bodyMedium: TextStyles.body2.copyWith(color: c.ink),
      labelLarge: TextStyles.label1.copyWith(color: c.ink),
      bodySmall: TextStyles.caption1.copyWith(color: c.inkMuted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.page,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyles.title1.copyWith(color: c.ink),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    // Edges by tone, not shadows (UI-21, UI-47): no card elevation anywhere.
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, minTouchTarget)),
        textStyle: const WidgetStatePropertyAll(TextStyles.label1),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm))),
        side: WidgetStatePropertyAll(BorderSide(color: c.lineStrong)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.action : c.surface),
        foregroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return c.inkMuted;
          return s.contains(WidgetState.selected) ? c.onAction : c.ink;
        }),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.action,
        minimumSize: const Size(minTouchTarget, minTouchTarget),
        textStyle: TextStyles.label1,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.action,
        foregroundColor: c.onAction,
        minimumSize: const Size(minTouchTarget, minTouchTarget),
        textStyle: TextStyles.label1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 56,
      iconColor: c.inkMuted,
      titleTextStyle: TextStyles.body1.copyWith(color: c.ink),
      subtitleTextStyle: TextStyles.body2.copyWith(color: c.inkMuted),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
