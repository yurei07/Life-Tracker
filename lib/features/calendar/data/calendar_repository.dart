import 'package:drift/drift.dart';
import 'package:life_tracker/core/notifications/reminder_entries.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:uuid/uuid.dart';

class CalendarRepository implements Syncable {
  CalendarRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<CalendarEvent>> watchEvents() {
    final query = _db.select(_db.calendarEvents)
      ..where((event) => event.deletedAt.isNull())
      ..orderBy([(event) => OrderingTerm.asc(event.date)]);
    return query.watch();
  }

  Stream<List<CalendarEvent>> watchByDate(String date) {
    final query = _db.select(_db.calendarEvents)
      ..where((event) => event.deletedAt.isNull() & event.date.equals(date))
      ..orderBy([
        (event) => OrderingTerm.asc(event.time),
        (event) => OrderingTerm.asc(event.title),
      ]);
    return query.watch();
  }

  Future<void> addEvent({
    required String title,
    required String date,
    String body = '',
    String? time,
    String priority = 'medium',
    int color = 0xFF6D9BFF,
    int reminderMinutes = -2,
    String reminderRepeat = 'once',
    List<ReminderEntry>? reminders,
  }) async {
    final now = DateTime.now();
    await _db
        .into(_db.calendarEvents)
        .insert(
          CalendarEventsCompanion.insert(
            id: _uuid.v4(),
            title: title,
            body: Value(body),
            date: date,
            time: Value(time),
            priority: Value(priority),
            color: Value(color),
            reminderMinutes: Value(reminderMinutes),
            reminderRepeat: Value(reminderRepeat),
            remindersJson: Value(
              encodeReminderEntries(reminders ?? const []),
            ),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
          ),
        );
  }

  Future<void> updateEvent(
    String id, {
    required String title,
    required String body,
    required String? time,
    required String priority,
    required int color,
    int reminderMinutes = -2,
    String? reminderRepeat,
    List<ReminderEntry>? reminders,
  }) async {
    final now = DateTime.now();
    await (_db.update(
      _db.calendarEvents,
    )..where((event) => event.id.equals(id))).write(
      CalendarEventsCompanion(
        title: Value(title),
        body: Value(body),
        time: Value(time),
        priority: Value(priority),
        color: Value(color),
        reminderMinutes: Value(reminderMinutes),
        reminderRepeat: Value(reminderRepeat ?? 'once'),
        remindersJson: reminders == null
            ? const Value.absent()
            : Value(encodeReminderEntries(reminders)),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteEvent(String id) async {
    final now = DateTime.now();
    await (_db.update(
      _db.calendarEvents,
    )..where((event) => event.id.equals(id))).write(
      CalendarEventsCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  /// Откатывает удаление события.
  Future<void> restoreEvent(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.calendarEvents)..where((event) => event.id.equals(id))).write(
      CalendarEventsCompanion(
        deletedAt: const Value(null),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final rows = await (_db.select(
      _db.calendarEvents,
    )..where((event) => event.changedAt.isBiggerThanValue(sinceMs))).get();
    return [
      for (final event in rows)
        SyncChange(
          table: 'calendar_events',
          id: event.id,
          changedAt: event.changedAt,
          deleted: event.deletedAt != null,
          data: {
            'id': event.id,
            'title': event.title,
            'body': event.body,
            'date': event.date,
            'time': event.time,
            'reminderMinutes': event.reminderMinutes,
            'reminderRepeat': event.reminderRepeat,
            'remindersJson': event.remindersJson,
            'priority': event.priority,
            'color': event.color,
          },
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table != 'calendar_events') continue;
        final existing = await (_db.select(
          _db.calendarEvents,
        )..where((event) => event.id.equals(change.id))).getSingleOrNull();
        if (existing != null && existing.changedAt >= change.changedAt) {
          continue;
        }

        final data = change.data;
        final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
        await _db
            .into(_db.calendarEvents)
            .insertOnConflictUpdate(
              CalendarEventsCompanion(
                id: Value(change.id),
                title: Value(data['title'] as String),
                body: Value((data['body'] as String?) ?? ''),
                date: Value(data['date'] as String),
                time: Value(data['time'] as String?),
                priority: Value(
                  data['priority'] as String? ?? existing?.priority ?? 'medium',
                ),
                color: Value(data['color'] as int? ?? 0xFF6D9BFF),
                reminderMinutes: Value(
                  (data['reminderMinutes'] as num?)?.toInt() ??
                      existing?.reminderMinutes ??
                      -2,
                ),
                reminderRepeat: Value(
                  (data['reminderRepeat'] as String?)?.trim().isNotEmpty == true
                      ? data['reminderRepeat'] as String
                      : existing?.reminderRepeat ?? 'once',
                ),
                remindersJson: Value(
                  data.containsKey('remindersJson')
                      ? data['remindersJson'] as String?
                      : existing?.remindersJson,
                ),
                changedAt: Value(change.changedAt),
                updatedAt: Value(changedAt),
                deletedAt: Value(change.deleted ? changedAt : null),
              ),
            );
      }
    });
  }
}
