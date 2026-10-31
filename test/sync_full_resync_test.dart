import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/sync/syncable.dart';

class _FakeRepository implements Syncable {
  int lastSince = -1;

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    lastSince = sinceMs;
    return const [
      SyncChange(
        table: 'notes',
        id: 'n1',
        changedAt: 42,
        deleted: false,
        data: {'title': 'Заметка'},
      ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) async {}
}

void main() {
  test('полная синхронизация сбрасывает курсор и дату отправки', () async {
    final store = MemorySyncStateStore();
    await store.writeInt('sync.cursor', 91);
    await store.writeInt('sync.pushedAt', 999);
    await store.writeString('sync.server', defaultSyncBaseUrl);
    late Map<String, dynamic> requestBody;
    final client = MockClient((request) async {
      requestBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({'cursor': 92, 'changes': []}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final repository = _FakeRepository();
    final service = SyncService(
      repositories: [repository],
      store: store,
      client: client,
    );
    addTearDown(service.dispose);

    final result = await service.sync(
      baseUrl: defaultSyncBaseUrl,
      token: 'token',
      fullResync: true,
    );

    expect(requestBody['cursor'], 0);
    expect(requestBody['changes'], hasLength(1));
    expect(repository.lastSince, 0);
    expect(await store.readInt('sync.cursor'), 92);
    expect(await store.readInt('sync.pushedAt'), 42);
    expect(result.sent, 1);
    expect(result.received, 0);
  });

  test('обычная синхронизация продолжает с сохранённого курсора', () async {
    final store = MemorySyncStateStore();
    await store.writeInt('sync.cursor', 91);
    await store.writeInt('sync.pushedAt', 999);
    await store.writeString('sync.server', defaultSyncBaseUrl);
    late Map<String, dynamic> requestBody;
    final client = MockClient((request) async {
      requestBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({'cursor': 92, 'changes': []}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final repository = _FakeRepository();
    final service = SyncService(
      repositories: [repository],
      store: store,
      client: client,
    );
    addTearDown(service.dispose);

    await service.sync(baseUrl: defaultSyncBaseUrl, token: 'token');

    expect(requestBody['cursor'], 91);
    expect(repository.lastSince, 999);
  });
}
