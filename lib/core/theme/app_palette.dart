import 'package:flutter/material.dart';

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

class PaletteColors {
  const PaletteColors({
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.tertiary,
    required this.onTertiary,
    required this.error,
    required this.onError,
    required this.surface,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.outline,
    required this.shadow,
  });

  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;
  final Color tertiary;
  final Color onTertiary;
  final Color error;
  final Color onError;
  final Color surface;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color outline;
  final Color shadow;

  ColorScheme toScheme(Brightness brightness) {
    return ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.alphaBlend(
        primary.withValues(alpha: 0.25),
        surface,
      ),
      onPrimaryContainer: onSurface,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: Color.alphaBlend(
        secondary.withValues(alpha: 0.2),
        surface,
      ),
      onSecondaryContainer: onSurface,
      tertiary: tertiary,
      onTertiary: onTertiary,
      tertiaryContainer: Color.alphaBlend(
        tertiary.withValues(alpha: 0.2),
        surface,
      ),
      onTertiaryContainer: onSurface,
      error: error,
      onError: onError,
      errorContainer: Color.alphaBlend(error.withValues(alpha: 0.2), surface),
      onErrorContainer: onSurface,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerLowest: surface,
      surfaceContainerLow: _mix(surface, surfaceVariant, 0.5),
      surfaceContainer: surfaceVariant,
      surfaceContainerHigh: _mix(surfaceVariant, outline, 0.3),
      surfaceContainerHighest: _mix(surfaceVariant, outline, 0.5),
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: _mix(outline, surface, 0.5),
      shadow: shadow,
      inverseSurface: onSurface,
      onInverseSurface: surface,
      inversePrimary: primary,
    );
  }
}

class AppPalette {
  const AppPalette({
    required this.id,
    required this.name,
    required this.dark,
    required this.light,
  });

  final String id;
  final String name;
  final PaletteColors dark;
  final PaletteColors light;
}

const lilacAmoled = AppPalette(
  id: 'lilac',
  name: 'Lilac AMOLED',
  dark: PaletteColors(
    primary: Color(0xFFB58FFF),
    onPrimary: Color(0xFF000000),
    secondary: Color(0xFFC79AFF),
    onSecondary: Color(0xFF000000),
    tertiary: Color(0xFFD8B4FF),
    onTertiary: Color(0xFF000000),
    error: Color(0xFFFF6F9B),
    onError: Color(0xFF000000),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFE8D8FF),
    surfaceVariant: Color(0xFF110D1A),
    onSurfaceVariant: Color(0xFFB58FFF),
    outline: Color(0xFF4C3A70),
    shadow: Color(0xFF000000),
  ),
  light: PaletteColors(
    primary: Color(0xFF8A56D4),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFA074FF),
    onSecondary: Color(0xFFFFFFFF),
    tertiary: Color(0xFFB375FF),
    onTertiary: Color(0xFFFFFFFF),
    error: Color(0xFFFF5286),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFFBF8FF),
    onSurface: Color(0xFF1A1428),
    surfaceVariant: Color(0xFFE8E0F8),
    onSurfaceVariant: Color(0xFF8A56D4),
    outline: Color(0xFF9B85C2),
    shadow: Color(0xFFE2D8F5),
  ),
);

const oxocarbon = AppPalette(
  id: 'oxocarbon',
  name: 'Oxocarbon',
  dark: PaletteColors(
    primary: Color(0xFF33B1FF),
    onPrimary: Color(0xFF161616),
    secondary: Color(0xFF42BE65),
    onSecondary: Color(0xFF161616),
    tertiary: Color(0xFFBE95FF),
    onTertiary: Color(0xFF161616),
    error: Color(0xFFEE5396),
    onError: Color(0xFF161616),
    surface: Color(0xFF161616),
    onSurface: Color(0xFFF2F4F8),
    surfaceVariant: Color(0xFF262626),
    onSurfaceVariant: Color(0xFFDDE1E6),
    outline: Color(0xFF525252),
    shadow: Color(0xFF000000),
  ),
  light: PaletteColors(
    primary: Color(0xFF0F62FE),
    onPrimary: Color(0xFFF2F4F8),
    secondary: Color(0xFF37A054),
    onSecondary: Color(0xFFF2F4F8),
    tertiary: Color(0xFF673AB7),
    onTertiary: Color(0xFFF2F4F8),
    error: Color(0xFFEE5396),
    onError: Color(0xFFF2F4F8),
    surface: Color(0xFFF2F4F8),
    onSurface: Color(0xFF161616),
    surfaceVariant: Color(0xFFDDE1E6),
    onSurfaceVariant: Color(0xFF393939),
    outline: Color(0xFF525252),
    shadow: Color(0xFFFFFFFF),
  ),
);

const roseyAmoled = AppPalette(
  id: 'rosey',
  name: 'Rosey AMOLED',
  dark: PaletteColors(
    primary: Color(0xFFFF8CB3),
    onPrimary: Color(0xFF000000),
    secondary: Color(0xFFFFB3CC),
    onSecondary: Color(0xFF000000),
    tertiary: Color(0xFFFFCCE0),
    onTertiary: Color(0xFF000000),
    error: Color(0xFFFF99B8),
    onError: Color(0xFF000000),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFFFE0EB),
    surfaceVariant: Color(0xFF1A0F16),
    onSurfaceVariant: Color(0xFFFF8CB3),
    outline: Color(0xFF5A3F4D),
    shadow: Color(0xFF000000),
  ),
  light: PaletteColors(
    primary: Color(0xFFE3648E),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFFF0066),
    onSecondary: Color(0xFFFFFFFF),
    tertiary: Color(0xFFFF528B),
    onTertiary: Color(0xFFFFFFFF),
    error: Color(0xFFFF5789),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFFFF5FA),
    onSurface: Color(0xFF2C1822),
    surfaceVariant: Color(0xFFFAEAF1),
    onSurfaceVariant: Color(0xFFDE4A7B),
    outline: Color(0xFFB38099),
    shadow: Color(0xFFF0D0E0),
  ),
);

const nothingOs = AppPalette(
  id: 'nothing',
  name: 'Nothing OS',
  dark: PaletteColors(
    primary: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF000000),
    secondary: Color(0xFFD71921),
    onSecondary: Color(0xFFFFFFFF),
    tertiary: Color(0xFF8C8C8C),
    onTertiary: Color(0xFF000000),
    error: Color(0xFFD71921),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFF2F2F2),
    surfaceVariant: Color(0xFF141414),
    onSurfaceVariant: Color(0xFF9A9A9A),
    outline: Color(0xFF2B2B2B),
    shadow: Color(0xFF000000),
  ),
  light: PaletteColors(
    primary: Color(0xFF000000),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFD71921),
    onSecondary: Color(0xFFFFFFFF),
    tertiary: Color(0xFF7A7A7A),
    onTertiary: Color(0xFFFFFFFF),
    error: Color(0xFFD71921),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFF4F4F4),
    onSurface: Color(0xFF0B0B0B),
    surfaceVariant: Color(0xFFE6E6E6),
    onSurfaceVariant: Color(0xFF5C5C5C),
    outline: Color(0xFFCFCFCF),
    shadow: Color(0x22000000),
  ),
);

const appPalettes = [nothingOs, lilacAmoled, oxocarbon, roseyAmoled];

AppPalette paletteById(String id) {
  for (final palette in appPalettes) {
    if (palette.id == id) return palette;
  }
  return nothingOs;
}
