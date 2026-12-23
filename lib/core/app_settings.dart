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
  static const _nothingDesignKey = 'settings.nothingDesign.v2';

  @override
  String build() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (!(prefs.getBool(_nothingDesignKey) ?? false)) {
      prefs.setBool(_nothingDesignKey, true);
      prefs.setString(_paletteKey, nothing.id);
      return nothing.id;
    }
    return prefs.getString(_paletteKey) ?? nothing.id;
  }

  void setPalette(String id) {
    ref.read(sharedPreferencesProvider).setString(_paletteKey, id);
    state = id;
  }
}

final paletteIdProvider = NotifierProvider<PaletteController, String>(
  PaletteController.new,
);

const _dayEndShiftKey = 'settings.dayEndShift';

/// «Конец дня» в минутах после полуночи (0–300). Записи, сделанные ночью
/// раньше этого момента, относятся к предыдущему логическому дню.
class DayEndShiftController extends Notifier<int> {
  @override
  int build() {
    return ref
        .read(sharedPreferencesProvider)
        .getInt(_dayEndShiftKey)
        ?.clamp(0, 300) ?? 0;
  }

  void setMinutes(int minutes) {
    final clamped = minutes.clamp(0, 300);
    ref
        .read(sharedPreferencesProvider)
        .setInt(_dayEndShiftKey, clamped);
    state = clamped;
  }
}

final dayEndShiftProvider = NotifierProvider<DayEndShiftController, int>(
  DayEndShiftController.new,
);

const _freezeLimitKey = 'habits.freezeLimit';

/// Сколько заморозок («grace days») доступно за неделю. Серия не рвётся
/// в замороженный день; лимит настраивается в параметрах.
class FreezeLimitController extends Notifier<int> {
  @override
  int build() {
    return ref
        .read(sharedPreferencesProvider)
        .getInt(_freezeLimitKey)
        ?.clamp(1, 3) ?? 1;
  }

  void setLimit(int limit) {
    final clamped = limit.clamp(1, 3);
    ref.read(sharedPreferencesProvider).setInt(_freezeLimitKey, clamped);
    state = clamped;
  }
}

final freezeLimitProvider = NotifierProvider<FreezeLimitController, int>(
  FreezeLimitController.new,
);

const _includeHabitsKey = 'progress.includeHabits';

/// Учитывать ли выполненные привычки в общем дневном прогрессе
/// наравне с задачами.
class IncludeHabitsController extends Notifier<bool> {
  @override
  bool build() {
    return ref.read(sharedPreferencesProvider).getBool(_includeHabitsKey) ?? true;
  }

  void setIncluded(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_includeHabitsKey, value);
    state = value;
  }
}

final includeHabitsInDayProgressProvider =
    NotifierProvider<IncludeHabitsController, bool>(
      IncludeHabitsController.new,
    );

const _focusLimitKey = 'progress.focusLimit';

/// Сколько пунктов показывается в списке задач «сегодня» на главной —
/// «главный фокус дня». 0 — не ограничивать.
class FocusLimitController extends Notifier<int> {
  @override
  int build() {
    return ref
            .read(sharedPreferencesProvider)
            .getInt(_focusLimitKey)
            ?.clamp(0, 20) ??
        6;
  }

  void setLimit(int value) {
    final clamped = value.clamp(0, 20);
    ref.read(sharedPreferencesProvider).setInt(_focusLimitKey, clamped);
    state = clamped;
  }
}

final focusLimitProvider = NotifierProvider<FocusLimitController, int>(
  FocusLimitController.new,
);

const _compactCardsKey = 'appearance.compactCards';

/// Автоматическая «неделя разгрузки»: пятая неделя 35-дневного цикла
/// проходит без штрафов и с меньшей нормой.
class AutoRecoveryController extends Notifier<bool> {
  static const _key = 'xp.autoRecovery';

  @override
  bool build() {
    return ref.read(sharedPreferencesProvider).getBool(_key) ?? true;
  }

  void setEnabled(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_key, value);
    state = value;
  }
}

final autoRecoveryProvider = NotifierProvider<AutoRecoveryController, bool>(
  AutoRecoveryController.new,
);

/// Компактность карточек в списках (меньше вертикальных отступов).
class CompactCardsController extends Notifier<bool> {
  @override
  bool build() {
    return ref.read(sharedPreferencesProvider).getBool(_compactCardsKey) ?? false;
  }

  void setCompact(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_compactCardsKey, value);
    state = value;
  }
}

final compactCardsProvider = NotifierProvider<CompactCardsController, bool>(
  CompactCardsController.new,
);
