import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/theme/app_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider должен быть переопределён в main',
  );
});

const _localeKey = 'settings.locale';
const _themeModeKey = 'settings.themeMode';
const _paletteKey = 'settings.palette';
const _legacyPaletteRestoreKey = 'settings.legacyPaletteRestore';

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final code =
        ref.read(sharedPreferencesProvider).getString(_localeKey) ?? 'ru';
    return Locale(code);
  }

  void setLocale(Locale locale) {
    ref
        .read(sharedPreferencesProvider)
        .setString(_localeKey, locale.languageCode);
    state = locale;
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final name = ref.read(sharedPreferencesProvider).getString(_themeModeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => ThemeMode.dark,
    );
  }

  void setMode(ThemeMode mode) {
    ref.read(sharedPreferencesProvider).setString(_themeModeKey, mode.name);
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class PaletteController extends Notifier<String> {
  @override
  String build() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (!(prefs.getBool(_legacyPaletteRestoreKey) ?? false)) {
      prefs.setBool(_legacyPaletteRestoreKey, true);
      if (prefs.getString(_paletteKey) == 'nothing') {
        prefs.setString(_paletteKey, lilacAmoled.id);
      }
    }
    return prefs.getString(_paletteKey) ?? lilacAmoled.id;
  }

  void setPalette(String id) {
    ref.read(sharedPreferencesProvider).setString(_paletteKey, id);
    state = id;
  }
}

final paletteIdProvider = NotifierProvider<PaletteController, String>(
  PaletteController.new,
);
