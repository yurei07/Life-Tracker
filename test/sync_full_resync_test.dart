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


class _EchoRepository implements Syncable {
  _EchoRepository(this.changes);
  final List<SyncChange> changes;

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async => List.of(changes);

  @override
  Future<void> applyChanges(List<SyncChange> incoming) async {
    // как реальный репозиторий: применённая строка становится локальной
  }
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

  test('полученные изменения не отправляются обратно эхом', () async {
  final store = MemorySyncStateStore();
  await store.writeInt('sync.pushedAt', 0);
  await store.writeString('sync.server', defaultSyncBaseUrl);
  final bodies = <Map<String, dynamic>>[];
  var round = 0;
  final client = MockClient((request) async {
    bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
    round++;
    if (round == 1) {
      return http.Response(
        jsonEncode({
          'cursor': 5,
          'changes': [
            {
              'table': 'notes',
              'id': 'n1',
              'changedAt': 500,
              'deleted': false,
              'data': {'title': 'с сервера'},
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      jsonEncode({'cursor': 6, 'changes': []}),
      200,
      headers: {'content-type': 'application/json'},
    );
  });
  final localChanges = <SyncChange>[];
  final repository = _EchoRepository(localChanges);
  final service = SyncService(
    repositories: [repository],
    store: store,
    client: client,
  );
  addTearDown(service.dispose);

  // Первый цикл: ничего не отправляем, получаем изменение n1 (changedAt=500).
  await service.sync(baseUrl: defaultSyncBaseUrl, token: 'token');
  // Репозиторий применил входящее — как реальный drift-репозиторий,
  // строка локально получила changedAt=500 и попадёт в следующую выгрузку.
  localChanges.add(
    const SyncChange(
      table: 'notes',
      id: 'n1',
      changedAt: 500,
      deleted: false,
      data: {'title': 'с сервера'},
    ),
  );

  // Второй цикл: то же самое изменение не должно уйти обратно.
  final second = await service.sync(baseUrl: defaultSyncBaseUrl, token: 'token');
  expect(bodies[1]['changes'], isEmpty);
  expect(second.sent, 0);
});
}
