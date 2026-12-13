import 'package:drift/drift.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';

/// Ежедневные чек-ины (настроение, энергия, сон, заметка дня).
/// Идентификатор записи — ключ дня, поэтому повторное сохранение
/// просто перезаписывает день.
class DayEntryRepository implements Syncable {
  DayEntryRepository(this._db);

  final AppDatabase _db;

  Stream<List<DayEntry>> watchEntries() {
    final query = _db.select(_db.dayEntries)
      ..where((entry) => entry.deletedAt.isNull())
      ..orderBy([(entry) => OrderingTerm.desc(entry.day)]);
    return query.watch();
  }

  Future<DayEntry?> entryForDay(String day) {
    final query = _db.select(_db.dayEntries)
      ..where(
        (entry) => entry.day.equals(day) & entry.deletedAt.isNull(),
      );
    return query.getSingleOrNull();
  }

  /// Сохраняет чек-ин дня целиком; null-поля затирают прежние значения.
  Future<void> saveEntry({
    required String day,
    int? mood,
    int? energy,
    double? sleepHours,
    String note = '',
  }) async {
    final now = DateTime.now();
    await _db.into(_db.dayEntries).insertOnConflictUpdate(
      DayEntriesCompanion.insert(
        id: day,
        day: day,
        mood: Value(mood),
        energy: Value(energy),
        sleepHours: Value(sleepHours),
        note: Value(note),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: now,
        deletedAt: const Value(null),
      ),
    );
  }

  Future<void> deleteEntry(String day) async {
    final now = DateTime.now();
    await (_db.update(_db.dayEntries)
          ..where((entry) => entry.day.equals(day)))
        .write(
      DayEntriesCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final entries = await (_db.select(_db.dayEntries)
          ..where((entry) => entry.changedAt.isBiggerThanValue(sinceMs)))
        .get();
    return [
      for (final entry in entries)
        SyncChange(
          table: 'day_entries',
          id: entry.id,
          changedAt: entry.changedAt,
          deleted: entry.deletedAt != null,
          data: _entryData(entry),
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table != 'day_entries') continue;
        await _applyEntry(change);
      }
    });
  }

  Future<void> _applyEntry(SyncChange change) async {
    final existing = await (_db.select(_db.dayEntries)
          ..where((entry) => entry.id.equals(change.id)))
        .getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db.into(_db.dayEntries).insertOnConflictUpdate(
      DayEntriesCompanion(
        id: Value(change.id),
        day: Value(data['day'] as String? ?? existing?.day ?? change.id),
        mood: Value((data['mood'] as num?)?.toInt() ?? existing?.mood),
        energy: Value((data['energy'] as num?)?.toInt() ?? existing?.energy),
        sleepHours: Value(
          (data['sleepHours'] as num?)?.toDouble() ?? existing?.sleepHours,
        ),
        note: Value(data['note'] as String? ?? existing?.note ?? ''),
        changedAt: Value(change.changedAt),
        updatedAt: Value(changedAt),
        deletedAt: Value(change.deleted ? changedAt : null),
      ),
    );
  }
}

Map<String, dynamic> _entryData(DayEntry entry) {
  return {
    'id': entry.id,
    'day': entry.day,
    'mood': entry.mood,
    'energy': entry.energy,
    'sleepHours': entry.sleepHours,
    'note': entry.note,
  };
}
