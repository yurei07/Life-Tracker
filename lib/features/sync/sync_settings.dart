import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';

const _baseUrlKey = 'sync.baseUrl';
const _tokenKey = 'sync.token';
const _autoOnStartKey = 'sync.autoOnStart';
const _intervalKey = 'sync.intervalMinutes';

class SyncSettings {
  const SyncSettings({
    required this.baseUrl,
    required this.token,
    required this.autoOnStart,
    required this.intervalMinutes,
  });

  static const defaults = SyncSettings(
    baseUrl: 'http://100.91.133.84:8787',
    token: '',
    autoOnStart: true,
    intervalMinutes: 15,
  );

  final String baseUrl;
  final String token;
  final bool autoOnStart;
  final int intervalMinutes;

  bool get isConfigured => baseUrl.trim().isNotEmpty && token.trim().isNotEmpty;

  SyncSettings copyWith({
    String? baseUrl,
    String? token,
    bool? autoOnStart,
    int? intervalMinutes,
  }) {
    return SyncSettings(
      baseUrl: baseUrl ?? this.baseUrl,
      token: token ?? this.token,
      autoOnStart: autoOnStart ?? this.autoOnStart,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
    );
  }
}

class SyncSettingsController extends Notifier<SyncSettings> {
  @override
  SyncSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return SyncSettings(
      baseUrl: prefs.getString(_baseUrlKey) ?? SyncSettings.defaults.baseUrl,
      token: prefs.getString(_tokenKey) ?? '',
      autoOnStart: prefs.getBool(_autoOnStartKey) ?? true,
      intervalMinutes: prefs.getInt(_intervalKey) ?? 15,
    );
  }

  Future<void> save(SyncSettings next) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final trimmed = next.copyWith(
      baseUrl: next.baseUrl.trim(),
      token: next.token.trim(),
    );
    await prefs.setString(_baseUrlKey, trimmed.baseUrl);
    await prefs.setString(_tokenKey, trimmed.token);
    await prefs.setBool(_autoOnStartKey, trimmed.autoOnStart);
    await prefs.setInt(_intervalKey, trimmed.intervalMinutes);
    state = trimmed;
  }
}

final syncSettingsProvider =
    NotifierProvider<SyncSettingsController, SyncSettings>(
      SyncSettingsController.new,
    );
