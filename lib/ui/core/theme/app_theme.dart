import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';

class CubePalette {
  CubePalette._();

  static Color stickerColor(CubeColor color) => switch (color) {
        CubeColor.white => const Color(0xFFF8FAFC),
        CubeColor.yellow => const Color(0xFFFACC15),
        CubeColor.green => const Color(0xFF22C55E),
        CubeColor.blue => const Color(0xFF2563EB),
        CubeColor.red => const Color(0xFFEF4444),
        CubeColor.orange => const Color(0xFFF97316),
      };

  static Color textOnSticker(CubeColor color) => switch (color) {
        CubeColor.white ||
        CubeColor.yellow ||
        CubeColor.green ||
        CubeColor.orange ||
        CubeColor.red =>
          const Color(0xFF0F172A),
        CubeColor.blue => const Color(0xFFF8FAFC),
      };

  /// Theme-aware high-contrast accent for semantic UI labels/badges.
  static Color readableAccent(Color base, Brightness brightness) {
    if (brightness == Brightness.dark) return base;
    final hsl = HSLColor.fromColor(base);
    return hsl.withLightness((hsl.lightness * 0.45).clamp(0.16, 0.28)).toColor();
  }

  static Color success(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFF4ADE80)
      : const Color(0xFF146C34);

  static Color error(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFF87171)
      : const Color(0xFF991B1B);

  static Color warning(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFFBBF24)
      : const Color(0xFF92400E);

  static Color faceAccent(CubeFace face) => stickerColor(face.homeColor);
}

class AppTheme {
  AppTheme._();

  static const _seed = Color(0xFF6366F1);

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF0F172A),
      surfaceContainerLowest: const Color(0xFF0B1120),
      surfaceContainerLow: const Color(0xFF151F33),
      surfaceContainer: const Color(0xFF1B263D),
      surfaceContainerHigh: const Color(0xFF23314D),
      surfaceContainerHighest: const Color(0xFF2D3E5E),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
      surfaceContainerLow: const Color(0xFFFFFFFF),
      surfaceContainer: const Color(0xFFF1F5F9),
      surfaceContainerHigh: const Color(0xFFE2E8F0),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFFF1F5F9),
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
