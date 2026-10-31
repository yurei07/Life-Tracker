import 'package:flutter/material.dart';
import 'package:life_tracker/shared/dot_grid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/core/theme/app_palette.dart';
import 'package:life_tracker/core/theme/custom_theme.dart';
import 'package:life_tracker/home/home_shell.dart';
import 'package:life_tracker/l10n/app_localizations.dart';

class LifeTrackerApp extends ConsumerWidget {
  const LifeTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = paletteById(ref.watch(paletteIdProvider));
    final custom = ref.watch(customThemeProvider);

    ThemeData buildTheme(Brightness brightness) {
      ColorScheme scheme;
      if (custom.useCustom && brightness == Brightness.dark) {
        scheme = ColorScheme(
          brightness: brightness,
          primary: custom.primary,
          onPrimary: Colors.black,
          secondary: custom.secondary,
          onSecondary: Colors.black,
          tertiary: custom.tertiary,
          onTertiary: Colors.black,
          error: const Color(0xFFFF6F9B),
          onError: Colors.black,
          surface: custom.background,
          onSurface: Colors.white,
          surfaceContainerLowest: custom.background,
          surfaceContainerLow: Color.alphaBlend(
            custom.primary.withValues(alpha: 0.08),
            custom.background,
          ),
          surfaceContainer: Color.alphaBlend(
            custom.primary.withValues(alpha: 0.12),
            custom.background,
          ),
          surfaceContainerHigh: Color.alphaBlend(
            custom.primary.withValues(alpha: 0.18),
            custom.background,
          ),
          surfaceContainerHighest: Color.alphaBlend(
            custom.primary.withValues(alpha: 0.24),
            custom.background,
          ),
          onSurfaceVariant: Colors.white70,
          outline: Color.alphaBlend(
            custom.primary.withValues(alpha: 0.4),
            custom.background,
          ),
          outlineVariant: Color.alphaBlend(
            custom.primary.withValues(alpha: 0.25),
            custom.background,
          ),
          shadow: Colors.black,
        );
      } else if (custom.useCustom && brightness == Brightness.light) {
        scheme = ColorScheme(
          brightness: brightness,
          primary: custom.primary,
          onPrimary: Colors.white,
          secondary: custom.secondary,
          onSecondary: Colors.white,
          tertiary: custom.tertiary,
          onTertiary: Colors.white,
          error: const Color(0xFFD62828),
          onError: Colors.white,
          surface: Colors.white,
          onSurface: const Color(0xFF1A1428),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFFBF8FF),
          surfaceContainer: const Color(0xFFF5F1FF),
          surfaceContainerHigh: const Color(0xFFEDE7FF),
          surfaceContainerHighest: const Color(0xFFE8E0F8),
          onSurfaceVariant: const Color(0xFF4C4459),
          outline: custom.primary.withValues(alpha: 0.4),
          outlineVariant: custom.primary.withValues(alpha: 0.25),
          shadow: Colors.black12,
        );
      } else if (brightness == Brightness.dark) {
        scheme = palette.dark.toScheme(brightness);
      } else {
        scheme = palette.light.toScheme(brightness);
      }

      return ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        fontFamily: custom.fontFamily == 'system' ? null : custom.fontFamily,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: AppBarTheme(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: scheme.onSurface,
            fontSize: 30,
            fontFamily: 'Doto',
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
        cardTheme: CardThemeData(
          color: scheme.surfaceContainerLow,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: scheme.outline),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: scheme.surfaceContainerHighest,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(shape: const StadiumBorder()),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: scheme.surface,
          indicatorColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? scheme.secondary
                  : scheme.onSurfaceVariant,
            ),
          ),
        ),
        dividerTheme: DividerThemeData(color: scheme.outline, space: 1),
      );
    }

    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      builder: (context, child) =>
          DotGridBackground(child: child ?? const SizedBox()),
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomeShell(),
    );
  }
}
