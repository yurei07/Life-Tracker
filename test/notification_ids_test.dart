import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/notifications/notification_ids.dart';
import 'package:life_tracker/features/sync/sync_service.dart';


void main() {
  late MemorySyncStateStore store;
  late NotificationIdRegistry registry;

  setUp(() {
    store = MemorySyncStateStore();
    registry = NotificationIdRegistry(store);
  });

  test('выдаёт разные id разным записям', () async {
    final a = await registry.allocate('task', 'a', 1);
    final b = await registry.allocate('task', 'b', 1);
    expect(a, isNot(equals(b)));
  });

  test('id стабилен между вызовами', () async {
    final a1 = await registry.allocate('task', 'a', 1);
    final a2 = await registry.allocate('task', 'a', 1);
    expect(a1, a2);
  });

  test('слоты: привычка занимает 8 подряд идущих id', () async {
    final base = await registry.allocate('habit', 'h', 8);
    final other = await registry.allocate('task', 't', 1);
    expect(other, base + 8);
    expect(base + 7, lessThan(other));
  });

  test('реестр переживает пересоздание (persist)', () async {
    final first = await registry.allocate('event', 'e', 1);
    final restored = NotificationIdRegistry(store);
    expect(await restored.allocate('event', 'e', 1), first);
  });

  test('когда счётчик кончился — реестр сбрасывается и не конфликтует', () async {
    final small = _SmallStore();
    final r = NotificationIdRegistry(small);
    final a = await r.allocate('task', 'a', 1);
    final b = await r.allocate('task', 'b', 1);
    expect(a, 0, reason: 'после сброса выдаёт с нуля');
    expect(b, 1);
    // повторное allocate не выдаёт другой id для той же записи
    expect(await r.allocate('task', 'a', 1), a);
  });
}

class _SmallStore implements SyncStateStore {
  int _next = 0x0fffffff;
  String? _map;

  @override
  Future<int> readInt(String key) async => _next;

  @override
  Future<void> writeInt(String key, int value) async => _next = value;

  @override
  Future<String?> readString(String key) async => _map;

  @override
  Future<void> writeString(String key, String value) async => _map = value;
}
