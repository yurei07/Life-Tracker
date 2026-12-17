import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';

/// Локальный журнал XP. Не синхронизируется и не попадает в бэкапы:
/// прокачка живёт на устройстве.
class XpRepository {
  XpRepository(this._db);

  final AppDatabase _db;

  Future<void> add({
    required String day,
    required String kind,
    required int delta,
    String? targetId,
    String note = '',
  }) async {
    await _db
        .into(_db.xpEvents)
        .insert(
          XpEventsCompanion.insert(
            day: day,
            kind: kind,
            delta: delta,
            targetId: Value(targetId),
            note: Value(note),
            createdAt: DateTime.now(),
          ),
        );
  }

  Future<List<XpEvent>> all() {
    final query = _db.select(_db.xpEvents)
      ..orderBy([(event) => OrderingTerm.desc(event.id)]);
    return query.get();
  }

  Future<List<XpEvent>> byKind(String kind) {
    final query = _db.select(_db.xpEvents)
      ..where((event) => event.kind.equals(kind));
    return query.get();
  }

  Future<bool> hasDayKind(String day, String kind) async {
    final query = _db.select(_db.xpEvents)
      ..where(
        (event) => event.day.equals(day) & event.kind.equals(kind),
      )
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  Future<void> deleteDayKind(String day, String kind) async {
    await (_db.delete(_db.xpEvents)
          ..where(
            (event) => event.day.equals(day) & event.kind.equals(kind),
          ))
        .go();
  }

  /// Последний день с положительным XP — для бонуса возвращения.
  Future<String?> lastPositiveDay() async {
    final query = _db.select(_db.xpEvents)
      ..where((event) => event.delta.isBiggerThanValue(0))
      ..orderBy([(event) => OrderingTerm.desc(event.day)])
      ..limit(1);
    final rows = await query.get();
    return rows.isEmpty ? null : rows.first.day;
  }
}
