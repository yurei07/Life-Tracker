import 'package:drift/drift.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:uuid/uuid.dart';

class HabitDraft {
  const HabitDraft({
    required this.name,
    required this.kind,
    required this.target,
    required this.unit,
    required this.schedule,
    required this.weekdays,
    required this.timesPerWeek,
    required this.color,
  });

  final String name;
  final HabitKind kind;
  final double target;
  final String unit;
  final ScheduleKind schedule;
  final int weekdays;
  final int timesPerWeek;
  final int color;
}

class HabitRepository implements Syncable {
  HabitRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Habit>> watchHabits() {
    final query = _db.select(_db.habits)
      ..where((habit) => habit.deletedAt.isNull())
      ..orderBy([
        (habit) => OrderingTerm.asc(habit.createdDay),
        (habit) => OrderingTerm.asc(habit.name),
      ]);
    return query.watch();
  }

  Stream<List<HabitLog>> watchLogs() {
    final query = _db.select(_db.habitLogs)
      ..where((log) => log.deletedAt.isNull());
    return query.watch();
  }

  Future<List<HabitLog>> logsForHabit(String habitId) {
    final query = _db.select(_db.habitLogs)
      ..where((log) => log.habitId.equals(habitId) & log.deletedAt.isNull());
    return query.get();
  }

  Future<void> createHabit(HabitDraft draft) async {
    final now = DateTime.now();
    await _db
        .into(_db.habits)
        .insert(
          HabitsCompanion.insert(
            id: _uuid.v4(),
            name: draft.name,
            kind: draft.kind,
            target: Value(draft.target),
            unit: Value(draft.unit),
            scheduleKind: draft.schedule,
            weekdays: Value(draft.weekdays),
            timesPerWeek: Value(draft.timesPerWeek),
            color: draft.color,
            createdDay: dayKey(now),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
          ),
        );
  }

  Future<void> updateHabit(String id, HabitDraft draft) async {
    final now = DateTime.now();
    await (_db.update(_db.habits)..where((habit) => habit.id.equals(id))).write(
      HabitsCompanion(
        name: Value(draft.name),
        kind: Value(draft.kind),
        target: Value(draft.target),
        unit: Value(draft.unit),
        scheduleKind: Value(draft.schedule),
        weekdays: Value(draft.weekdays),
        timesPerWeek: Value(draft.timesPerWeek),
        color: Value(draft.color),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteHabit(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.habits)..where((habit) => habit.id.equals(id))).write(
      HabitsCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setValue(String habitId, String day, double value) {
    if (value <= 0) return clearLog(habitId, day);
    return _upsertLog(habitId, day, LogStatus.done, value);
  }

  Future<bool> setFrozen(
    Habit habit,
    String day, {
    required bool frozen,
  }) async {
    if (!frozen) {
      await clearLog(habit.id, day);
      return true;
    }
    final logs = await logsForHabit(habit.id);
    if (!canFreeze(habit, logs, parseDayKey(day))) return false;
    await _upsertLog(habit.id, day, LogStatus.frozen, 0);
    return true;
  }

  Future<void> clearLog(String habitId, String day) async {
    final now = DateTime.now();
    await (_db.update(
      _db.habitLogs,
    )..where((log) => log.id.equals(logId(habitId, day)))).write(
      HabitLogsCompanion(
        deletedAt: Value(now),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> _upsertLog(
    String habitId,
    String day,
    LogStatus status,
    double value,
  ) async {
    final now = DateTime.now();
    await _db
        .into(_db.habitLogs)
        .insertOnConflictUpdate(
          HabitLogsCompanion.insert(
            id: logId(habitId, day),
            habitId: habitId,
            day: day,
            status: status,
            value: Value(value),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
            deletedAt: const Value(null),
          ),
        );
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final habits = await (_db.select(
      _db.habits,
    )..where((habit) => habit.changedAt.isBiggerThanValue(sinceMs))).get();
    final logs = await (_db.select(
      _db.habitLogs,
    )..where((log) => log.changedAt.isBiggerThanValue(sinceMs))).get();
    return [
      for (final habit in habits)
        SyncChange(
          table: 'habits',
          id: habit.id,
          changedAt: habit.changedAt,
          deleted: habit.deletedAt != null,
          data: _habitData(habit),
        ),
      for (final log in logs)
        SyncChange(
          table: 'habit_logs',
          id: log.id,
          changedAt: log.changedAt,
          deleted: log.deletedAt != null,
          data: _logData(log),
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table == 'habits') {
          await _applyHabit(change);
        } else if (change.table == 'habit_logs') {
          await _applyLog(change);
        }
      }
    });
  }

  Future<void> _applyHabit(SyncChange change) async {
    final existing = await (_db.select(
      _db.habits,
    )..where((habit) => habit.id.equals(change.id))).getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db
        .into(_db.habits)
        .insertOnConflictUpdate(
          HabitsCompanion(
            id: Value(change.id),
            name: Value(data['name'] as String),
            kind: Value(HabitKind.values.byName(data['kind'] as String)),
            target: Value((data['target'] as num).toDouble()),
            unit: Value(data['unit'] as String),
            scheduleKind: Value(
              ScheduleKind.values.byName(data['scheduleKind'] as String),
            ),
            weekdays: Value(data['weekdays'] as int),
            timesPerWeek: Value(data['timesPerWeek'] as int),
            color: Value(data['color'] as int),
            createdDay: Value(data['createdDay'] as String),
            changedAt: Value(change.changedAt),
            updatedAt: Value(changedAt),
            deletedAt: Value(change.deleted ? changedAt : null),
          ),
        );
  }

  Future<void> _applyLog(SyncChange change) async {
    final existing = await (_db.select(
      _db.habitLogs,
    )..where((log) => log.id.equals(change.id))).getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db
        .into(_db.habitLogs)
        .insertOnConflictUpdate(
          HabitLogsCompanion(
            id: Value(change.id),
            habitId: Value(data['habitId'] as String),
            day: Value(data['day'] as String),
            status: Value(LogStatus.values.byName(data['status'] as String)),
            value: Value((data['value'] as num).toDouble()),
            changedAt: Value(change.changedAt),
            updatedAt: Value(changedAt),
            deletedAt: Value(change.deleted ? changedAt : null),
          ),
        );
  }
}

Map<String, dynamic> _habitData(Habit habit) {
  return {
    'id': habit.id,
    'name': habit.name,
    'kind': habit.kind.name,
    'target': habit.target,
    'unit': habit.unit,
    'scheduleKind': habit.scheduleKind.name,
    'weekdays': habit.weekdays,
    'timesPerWeek': habit.timesPerWeek,
    'color': habit.color,
    'createdDay': habit.createdDay,
  };
}

Map<String, dynamic> _logData(HabitLog log) {
  return {
    'id': log.id,
    'habitId': log.habitId,
    'day': log.day,
    'status': log.status.name,
    'value': log.value,
  };
}
