import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CustomThemeConfig {
  const CustomThemeConfig({
    this.useCustom = false,
    this.primary = const Color(0xFF8B7BFF),
    this.secondary = const Color(0xFFB58FFF),
    this.tertiary = const Color(0xFFD8B4FF),
    this.background = const Color(0xFF000000),
    this.fontFamily = 'Inter',
  });

  final bool useCustom;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color background;
  final String fontFamily;

  CustomThemeConfig copyWith({
    bool? useCustom,
    Color? primary,
    Color? secondary,
    Color? tertiary,
    Color? background,
    String? fontFamily,
  }) {
    return CustomThemeConfig(
      useCustom: useCustom ?? this.useCustom,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
      background: background ?? this.background,
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }
}

class CustomThemeController extends Notifier<CustomThemeConfig> {
  static const _useCustom = 'theme.custom.use';
  static const _primary = 'theme.custom.primary';
  static const _secondary = 'theme.custom.secondary';
  static const _tertiary = 'theme.custom.tertiary';
  static const _background = 'theme.custom.background';
  static const _font = 'theme.custom.font';
  static const _legacyFontRestoreKey = 'theme.legacyFontRestore';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  CustomThemeConfig build() {
    final useCustom = _prefs.getBool(_useCustom) ?? false;
    final primary = Color(_prefs.getInt(_primary) ?? 0xFF8B7BFF);
    final secondary = Color(_prefs.getInt(_secondary) ?? 0xFFB58FFF);
    final tertiary = Color(_prefs.getInt(_tertiary) ?? 0xFFD8B4FF);
    final background = Color(_prefs.getInt(_background) ?? 0xFF000000);
    var fontFamily = _prefs.getString(_font) ?? 'Inter';
    if (!(_prefs.getBool(_legacyFontRestoreKey) ?? false)) {
      _prefs.setBool(_legacyFontRestoreKey, true);
      if (fontFamily == 'SpaceGrotesk') {
        fontFamily = 'Inter';
        _prefs.setString(_font, fontFamily);
      }
    }
    return CustomThemeConfig(
      useCustom: useCustom,
      primary: primary,
      secondary: secondary,
      tertiary: tertiary,
      background: background,
      fontFamily: fontFamily,
    );
  }

  Future<void> save(CustomThemeConfig config) async {
    await _prefs.setBool(_useCustom, config.useCustom);
    await _prefs.setInt(_primary, config.primary.toARGB32());
    await _prefs.setInt(_secondary, config.secondary.toARGB32());
    await _prefs.setInt(_tertiary, config.tertiary.toARGB32());
    await _prefs.setInt(_background, config.background.toARGB32());
    await _prefs.setString(_font, config.fontFamily);
    state = config;
  }

  Future<void> reset() async {
    const def = CustomThemeConfig();
    await save(def);
  }
}

final customThemeProvider =
    NotifierProvider<CustomThemeController, CustomThemeConfig>(
      CustomThemeController.new,
    );

class SavedThemePalette {
  const SavedThemePalette({
    required this.id,
    required this.name,
    required this.config,
  });

  factory SavedThemePalette.fromJson(Map<String, dynamic> json) {
    final config = json['config'];
    final map = config is Map ? Map<String, dynamic>.from(config) : const {};
    return SavedThemePalette(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Палитра',
      config: CustomThemeConfig(
        useCustom: true,
        primary: Color((map['primary'] as int?) ?? 0xFF8B7BFF),
        secondary: Color((map['secondary'] as int?) ?? 0xFFB58FFF),
        tertiary: Color((map['tertiary'] as int?) ?? 0xFFD8B4FF),
        background: Color((map['background'] as int?) ?? 0xFF000000),
        fontFamily: map['fontFamily'] as String? ?? 'Inter',
      ),
    );
  }

  final String id;
  final String name;
  final CustomThemeConfig config;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'config': {
      'primary': config.primary.toARGB32(),
      'secondary': config.secondary.toARGB32(),
      'tertiary': config.tertiary.toARGB32(),
      'background': config.background.toARGB32(),
      'fontFamily': config.fontFamily,
    },
  };
}

class SavedPalettesController extends Notifier<List<SavedThemePalette>> {
  static const _key = 'theme.custom.saved';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  List<SavedThemePalette> build() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            SavedThemePalette.fromJson(Map<String, dynamic>.from(item)),
      ].where((palette) => palette.id.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(String name, CustomThemeConfig config) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final palette = SavedThemePalette(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: clean,
      config: config.copyWith(useCustom: true),
    );
    final next = [...state, palette];
    await _persist(next);
  }

  Future<void> remove(String id) async {
    await _persist(state.where((palette) => palette.id != id).toList());
  }

  Future<void> _persist(List<SavedThemePalette> palettes) async {
    await _prefs.setString(
      _key,
      jsonEncode([for (final palette in palettes) palette.toJson()]),
    );
    state = palettes;
  }
}

final savedPalettesProvider =
    NotifierProvider<SavedPalettesController, List<SavedThemePalette>>(
      SavedPalettesController.new,
    );
