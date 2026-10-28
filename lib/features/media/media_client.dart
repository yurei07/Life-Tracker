import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';

class MediaClient {
  MediaClient({required this.baseUrl, required this.token, http.Client? client})
    : _client = client ?? http.Client();

  final String baseUrl;
  final String token;
  final http.Client _client;

  Map<String, String> get headers => {'Authorization': 'Bearer $token'};

  String urlFor(String id) => '$baseUrl/api/media/$id';

  Future<void> upload({
    required String id,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (baseUrl.isEmpty || token.isEmpty) {
      throw const SyncException(SyncErrorCode.notConfigured);
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(urlFor(id)),
            headers: {...headers, 'Content-Type': mimeType},
            body: bytes,
          )
          .timeout(const Duration(seconds: 60));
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
  }

  void close() => _client.close();

  Future<void> delete(String id) async {
    if (baseUrl.isEmpty || token.isEmpty) {
      throw const SyncException(SyncErrorCode.notConfigured);
    }
    final http.Response response;
    try {
      response = await _client
          .delete(Uri.parse(urlFor(id)), headers: headers)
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
    if (response.statusCode != 200 && response.statusCode != 404) {
      throw const SyncException(SyncErrorCode.server);
    }
  }
}

final mediaClientProvider = Provider<MediaClient>((ref) {
  final settings = ref.watch(syncSettingsProvider);
  final client = MediaClient(
    baseUrl: settings.baseUrl.trim().replaceAll(RegExp(r'/+$'), ''),
    token: settings.token.trim(),
  );
  ref.onDispose(client.close);
  return client;
});
