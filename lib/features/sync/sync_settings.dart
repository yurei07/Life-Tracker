import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';

const _baseUrlKey = 'sync.baseUrl';
const _tokenKey = 'sync.token';
const _autoOnStartKey = 'sync.autoOnStart';
const _intervalKey = 'sync.intervalMinutes';

const defaultSyncBaseUrl = 'http://100.91.133.84:8787';

/// Brings a user-entered address to the form the sync client expects.
/// The old APK distributed from the static file server saved its address
/// (`100.94.233.111:8888`) as the sync server; that server only serves APK
/// files and answers 501 to sync requests. Move such installs to the real
/// personal server automatically.
String normalizeSyncBaseUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final withScheme = trimmed.contains('://') ? trimmed : 'http://$trimmed';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || uri.host.isEmpty) return trimmed;
  if (uri.host == '100.94.233.111') return defaultSyncBaseUrl;
  return withScheme
      .replaceFirst(RegExp(r'/+$'), '')
      .replaceFirst(RegExp(r'/api/sync$'), '');
}

class SyncSettings {
  const SyncSettings({
    required this.baseUrl,
    required this.token,
    required this.autoOnStart,
    required this.intervalMinutes,
  });

  static const defaults = SyncSettings(
    baseUrl: defaultSyncBaseUrl,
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
    final stored = prefs.getString(_baseUrlKey);
    final baseUrl = normalizeSyncBaseUrl(
      stored ?? SyncSettings.defaults.baseUrl,
    );
    if (stored != null && stored != baseUrl) {
      prefs.setString(_baseUrlKey, baseUrl);
    }
    return SyncSettings(
      baseUrl: baseUrl,
      token: prefs.getString(_tokenKey) ?? '',
      autoOnStart: prefs.getBool(_autoOnStartKey) ?? true,
      intervalMinutes: prefs.getInt(_intervalKey) ?? 15,
    );
  }

  Future<void> save(SyncSettings next) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final trimmed = next.copyWith(
      baseUrl: normalizeSyncBaseUrl(next.baseUrl),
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
