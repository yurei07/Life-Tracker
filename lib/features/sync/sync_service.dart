// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SyncErrorCode {
  notConfigured,
  badUrl,
  network,
  unauthorized,
  server,
  unknown,
}

class SyncException implements Exception {
  const SyncException(this.code);

  final SyncErrorCode code;
}

class SyncResult {
  const SyncResult({
    required this.sent,
    required this.received,
    required this.finishedAt,
  });

  final int sent;
  final int received;
  final DateTime finishedAt;
}

abstract interface class SyncStateStore {
  Future<int> readInt(String key);
  Future<void> writeInt(String key, int value);
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
}

class PrefsSyncStateStore implements SyncStateStore {
  PrefsSyncStateStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<int> readInt(String key) async => _prefs.getInt(key) ?? 0;

  @override
  Future<void> writeInt(String key, int value) => _prefs.setInt(key, value);

  @override
  Future<String?> readString(String key) async => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String value) =>
      _prefs.setString(key, value);
}

class MemorySyncStateStore implements SyncStateStore {
  final Map<String, int> _ints = {};
  final Map<String, String> _strings = {};

  @override
  Future<int> readInt(String key) async => _ints[key] ?? 0;

  @override
  Future<void> writeInt(String key, int value) async {
    _ints[key] = value;
  }

  @override
  Future<String?> readString(String key) async => _strings[key];

  @override
  Future<void> writeString(String key, String value) async {
    _strings[key] = value;
  }
}

class SyncService {
  SyncService({
    required List<Syncable> repositories,
    required SyncStateStore store,
    http.Client? client,
  }) : _repositories = repositories,
       _store = store,
       _client = client ?? http.Client();

  static const _cursorKey = 'sync.cursor';
  static const _pushedAtKey = 'sync.pushedAt';
  static const _serverKey = 'sync.server';
  static const _receivedKey = 'sync.receivedMap';

  /// Предел на карту полученных изменений: превышение сбрасывает карту,
  /// и эхо-фильтр временно перестаёт работать (это безопасно).
  static const _receivedLimit = 20000;

  final List<Syncable> _repositories;
  final SyncStateStore _store;
  final http.Client _client;

  Future<SyncResult> sync({
    required String baseUrl,
    required String token,
    bool fullResync = false,
  }) async {
    final trimmedToken = token.trim();
    final server = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (server.isEmpty || trimmedToken.isEmpty) {
      throw const SyncException(SyncErrorCode.notConfigured);
    }
    final uri = _syncUri(server);

    var received = _decodeReceived(await _store.readString(_receivedKey));
    if (fullResync || await _store.readString(_serverKey) != server) {
      received = {};
      await _store.writeInt(_cursorKey, 0);
      await _store.writeInt(_pushedAtKey, 0);
      await _store.writeString(_serverKey, server);
    }

    final cursor = await _store.readInt(_cursorKey);
    final pushedAt = await _store.readInt(_pushedAtKey);
    final collected = <SyncChange>[
      for (final repository in _repositories)
        ...await repository.changesSince(pushedAt),
    ];
    // Изменения, неизменные с момента получения с сервера, отправлять
    // обратно не нужно — сервер уже знает о них.
    final outgoing = <SyncChange>[
      for (final change in collected)
        if (received['${change.table}:${change.id}'] != change.changedAt)
          change,
    ];

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $trimmedToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'cursor': cursor,
              'changes': [for (final change in outgoing) change.toJson()],
            }),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const SyncException(SyncErrorCode.network);
    } on SocketException {
      throw const SyncException(SyncErrorCode.network);
    } on http.ClientException {
      throw const SyncException(SyncErrorCode.network);
    }

    if (response.statusCode == 401) {
      throw const SyncException(SyncErrorCode.unauthorized);
    }
    if (response.statusCode != 200) {
      throw const SyncException(SyncErrorCode.server);
    }

    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final incoming = [
      for (final item in body['changes'] as List<dynamic>)
        SyncChange.fromJson(item as Map<String, dynamic>),
    ];
    for (final repository in _repositories) {
      await repository.applyChanges(incoming);
    }

    for (final change in incoming) {
      received['${change.table}:${change.id}'] = change.changedAt;
    }
    if (received.length > _receivedLimit) received.clear();
    await _store.writeString(_receivedKey, jsonEncode(received));

    var newPushedAt = pushedAt;
    for (final change in outgoing) {
      if (change.changedAt > newPushedAt) newPushedAt = change.changedAt;
    }
    await _store.writeInt(_cursorKey, body['cursor'] as int);
    await _store.writeInt(_pushedAtKey, newPushedAt);

    return SyncResult(
      sent: outgoing.length,
      received: incoming.length,
      finishedAt: DateTime.now(),
    );
  }

  Map<String, int> _decodeReceived(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries) entry.key: entry.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  Uri _syncUri(String server) {
    final uri = Uri.tryParse(server);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw const SyncException(SyncErrorCode.badUrl);
    }
    return uri.replace(path: '/api/sync');
  }

  void dispose() => _client.close();
}
