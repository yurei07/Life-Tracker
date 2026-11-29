import 'dart:convert';

import 'package:life_tracker/features/sync/sync_service.dart';

/// Стабильные id уведомлений: каждому напоминанию выдаётся номер из
/// сохранённого счётчика, чтобы hash-коллизии не затирали напоминания
/// друг друга.
class NotificationIdRegistry {
  NotificationIdRegistry(this._store);

  static const _mapKey = 'notif.ids';
  static const _nextKey = 'notif.next';
  static const _maxId = 0x0fffffff;

  final SyncStateStore _store;

  /// Выдаёт базовый id для записи. Дальше вызываемый сам выбирает,
  /// сколько слотов занять (например, 8 для привычки — по дням недели).
  Future<int> allocate(String kind, String recordId, int slots) async {
    final map = _decode(await _store.readString(_mapKey));
    final key = '$kind:$recordId';
    final existing = map[key];
    if (existing != null) return existing;
    var next = await _store.readInt(_nextKey);
    if (next + slots > _maxId) {
      map.clear();
      next = 0;
    }
    map[key] = next;
    await _store.writeInt(_nextKey, next + slots);
    await _store.writeString(_mapKey, jsonEncode(map));
    return next;
  }

  Map<String, int> _decode(String? raw) {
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
}
