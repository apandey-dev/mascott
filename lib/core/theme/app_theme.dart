import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Monochrome, high-contrast color tokens for Day & Night themes.
/// Intentionally avoids multiple accent colors or chip palettes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.pillBackground,
    required this.pillSegmentActive,
    required this.trackInactive,
    required this.destructive,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color pillBackground;
  final Color pillSegmentActive;
  final Color trackInactive;
  final Color destructive;

  static const AppPalette day = AppPalette(
    canvas: Color(0xFFFAF9F6),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF3F2EE),
    border: Color(0xFFE6E4DF),
    textPrimary: Color(0xFF141413),
    textSecondary: Color(0xFF5C5C58),
    textMuted: Color(0xFF9C9B95),
    accent: Color(0xFF141413),
    onAccent: Color(0xFFFAF9F6),
    pillBackground: Color(0xF2FFFFFF),
    pillSegmentActive: Color(0xFF141413),
    trackInactive: Color(0xFFEAE8E2),
    destructive: Color(0xFF8C2D2D),
  );

  static const AppPalette night = AppPalette(
    canvas: Color(0xFF0A0A0B),
    surface: Color(0xFF131316),
    surfaceElevated: Color(0xFF1C1C20),
    border: Color(0xFF26262B),
    textPrimary: Color(0xFFF4F4F2),
    textSecondary: Color(0xFFA1A1A6),
    textMuted: Color(0xFF5E5E64),
    accent: Color(0xFFF4F4F2),
    onAccent: Color(0xFF0A0A0B),
    pillBackground: Color(0xF218181B),
    pillSegmentActive: Color(0xFFF4F4F2),
    trackInactive: Color(0xFF232328),
    destructive: Color(0xFFD66A6A),
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? pillBackground,
    Color? pillSegmentActive,
    Color? trackInactive,
    Color? destructive,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      pillBackground: pillBackground ?? this.pillBackground,
      pillSegmentActive: pillSegmentActive ?? this.pillSegmentActive,
      trackInactive: trackInactive ?? this.trackInactive,
      destructive: destructive ?? this.destructive,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      pillBackground: Color.lerp(pillBackground, other.pillBackground, t)!,
      pillSegmentActive:
          Color.lerp(pillSegmentActive, other.pillSegmentActive, t)!,
      trackInactive: Color.lerp(trackInactive, other.trackInactive, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  bool get isNight => Theme.of(this).brightness == Brightness.dark;
}

class AppTheme {
  AppTheme._();

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? AppPalette.night : AppPalette.day;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.canvas,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: palette.accent,
        onPrimary: palette.onAccent,
        secondary: palette.textSecondary,
        onSecondary: palette.onAccent,
        error: palette.destructive,
        onError: palette.onAccent,
        surface: palette.surface,
        onSurface: palette.textPrimary,
      ),
      dividerColor: palette.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 48,
          fontWeight: FontWeight.w400,
          letterSpacing: -1.0,
          color: palette.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 24,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.4,
          color: palette.textPrimary,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.1,
          color: palette.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Mali',
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
        ),
        labelMedium: TextStyle(
          fontFamily: 'Mali',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
          color: palette.textMuted,
        ),
      ),
      extensions: [palette],
    );
  }
}
