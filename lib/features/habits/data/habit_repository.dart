import 'package:drift/drift.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:life_tracker/shared/document/document_block.dart';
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
    this.description = '',
    this.blocks = const [],
    this.reminderTime,
    this.folder = 'personal',
    this.minTarget,
    this.maxTarget,
    this.difficulty = HabitDifficulty.norm,
  });

  final String name;
  final HabitKind kind;
  final double target;
  final double? minTarget;
  final double? maxTarget;
  final HabitDifficulty difficulty;
  final String unit;
  final ScheduleKind schedule;
  final int weekdays;
  final int timesPerWeek;
  final int color;
  final String description;
  final String? reminderTime;
  final String folder;
  final List<DocumentBlock> blocks;
}

class HabitSubtaskDraft {
  const HabitSubtaskDraft({
    this.id,
    required this.title,
    this.done = false,
    this.sortOrder = 0,
  });

  final String? id;
  final String title;
  final bool done;
  final int sortOrder;
}

class HabitSlotDraft {
  const HabitSlotDraft({
    this.id,
    required this.weekday,
    this.time,
    this.topic = '',
  });

  final String? id;
  final int weekday; // 1 = понедельник, 7 = воскресенье
  final String? time;
  final String topic;
}

class HabitRepository implements Syncable {
  HabitRepository(this._db, {this.hooks});

  final AppDatabase _db;

  /// Локальные XP за действия пользователя; в тестах не передаётся.
  final XpHooks? hooks;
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

  Stream<List<HabitSubtask>> watchSubtasks() {
    final query = _db.select(_db.habitSubtasks)
      ..where((subtask) => subtask.deletedAt.isNull())
      ..orderBy([(subtask) => OrderingTerm.asc(subtask.sortOrder)]);
    return query.watch();
  }

  Future<List<HabitSubtask>> subtasksForHabit(String habitId) {
    final query = _db.select(_db.habitSubtasks)
      ..where(
        (subtask) =>
            subtask.habitId.equals(habitId) & subtask.deletedAt.isNull(),
      )
      ..orderBy([(subtask) => OrderingTerm.asc(subtask.sortOrder)]);
    return query.get();
  }

  Future<List<HabitLog>> logsForHabit(String habitId) {
    final query = _db.select(_db.habitLogs)
      ..where((log) => log.habitId.equals(habitId) & log.deletedAt.isNull());
    return query.get();
  }

  Future<String> createHabit(HabitDraft draft) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await _db
        .into(_db.habits)
        .insert(
          HabitsCompanion.insert(
            id: id,
            name: draft.name,
            kind: draft.kind,
            target: Value(draft.target),
            minTarget: Value(draft.minTarget),
            maxTarget: Value(draft.maxTarget),
            difficulty: Value(draft.difficulty.name),
            unit: Value(draft.unit),
            scheduleKind: draft.schedule,
            weekdays: Value(draft.weekdays),
            timesPerWeek: Value(draft.timesPerWeek),
            color: draft.color,
            createdDay: dayKey(now),
            description: Value(draft.description),
            reminderTime: Value(draft.reminderTime),
            folder: Value(draft.folder),
            blocksJson: Value(
              draft.blocks.isEmpty ? null : encodeDocumentBlocks(draft.blocks),
            ),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> updateHabit(String id, HabitDraft draft) async {
    final now = DateTime.now();
    await (_db.update(_db.habits)..where((habit) => habit.id.equals(id))).write(
      HabitsCompanion(
        name: Value(draft.name),
        kind: Value(draft.kind),
        target: Value(draft.target),
        minTarget: Value(draft.minTarget),
        maxTarget: Value(draft.maxTarget),
        difficulty: Value(draft.difficulty.name),
        unit: Value(draft.unit),
        scheduleKind: Value(draft.schedule),
        weekdays: Value(draft.weekdays),
        timesPerWeek: Value(draft.timesPerWeek),
        color: Value(draft.color),
        description: Value(draft.description),
        reminderTime: Value(draft.reminderTime),
        folder: Value(draft.folder),
        blocksJson: Value(
          draft.blocks.isEmpty ? null : encodeDocumentBlocks(draft.blocks),
        ),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setDifficulty(String id, HabitDifficulty difficulty) async {
    final now = DateTime.now();
    await (_db.update(_db.habits)..where((habit) => habit.id.equals(id))).write(
      HabitsCompanion(
        difficulty: Value(difficulty.name),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> saveSubtasks(
    String habitId,
    List<HabitSubtaskDraft> drafts,
  ) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    final existing = await subtasksForHabit(habitId);
    final retained = drafts
        .map((draft) => draft.id)
        .whereType<String>()
        .toSet();
    await _db.transaction(() async {
      for (final old in existing) {
        if (retained.contains(old.id)) continue;
        await (_db.update(
          _db.habitSubtasks,
        )..where((subtask) => subtask.id.equals(old.id))).write(
          HabitSubtasksCompanion(
            deletedAt: Value(now),
            changedAt: Value(changedAt),
            updatedAt: Value(now),
          ),
        );
      }
      for (var index = 0; index < drafts.length; index++) {
        final draft = drafts[index];
        if (draft.title.trim().isEmpty) continue;
        if (draft.id == null) {
          await _db
              .into(_db.habitSubtasks)
              .insert(
                HabitSubtasksCompanion.insert(
                  id: _uuid.v4(),
                  habitId: habitId,
                  title: draft.title.trim(),
                  done: Value(draft.done),
                  sortOrder: Value(index),
                  changedAt: Value(changedAt),
                  updatedAt: now,
                ),
              );
        } else {
          await (_db.update(
            _db.habitSubtasks,
          )..where((subtask) => subtask.id.equals(draft.id!))).write(
            HabitSubtasksCompanion(
              title: Value(draft.title.trim()),
              done: Value(draft.done),
              sortOrder: Value(index),
              changedAt: Value(changedAt),
              updatedAt: Value(now),
              deletedAt: const Value(null),
            ),
          );
        }
      }
    });
  }

  Future<void> setSubtaskDone(String id, bool done) async {
    final now = DateTime.now();
    await (_db.update(
      _db.habitSubtasks,
    )..where((subtask) => subtask.id.equals(id))).write(
      HabitSubtasksCompanion(
        done: Value(done),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Stream<List<HabitSlot>> watchSlots() {
    final query = _db.select(_db.habitSlots)
      ..where((slot) => slot.deletedAt.isNull())
      ..orderBy([(slot) => OrderingTerm.asc(slot.habitId)]);
    return query.watch();
  }

  Future<List<HabitSlot>> slotsForHabit(String habitId) {
    final query = _db.select(_db.habitSlots)
      ..where((slot) => slot.habitId.equals(habitId) & slot.deletedAt.isNull())
      ..orderBy([(slot) => OrderingTerm.asc(slot.weekday)]);
    return query.get();
  }

  /// Сохраняет под-расписание привычки: строка = день недели + время + тема.
  Future<void> saveSlots(
    String habitId,
    List<HabitSlotDraft> drafts,
  ) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    final existing = await slotsForHabit(habitId);
    final retained = drafts.map((d) => d.id).whereType<String>().toSet();
    await _db.transaction(() async {
      for (final old in existing) {
        if (retained.contains(old.id)) continue;
        await (_db.update(
          _db.habitSlots,
        )..where((slot) => slot.id.equals(old.id))).write(
          HabitSlotsCompanion(
            deletedAt: Value(now),
            changedAt: Value(changedAt),
            updatedAt: Value(now),
          ),
        );
      }
      for (final draft in drafts) {
        final time = (draft.time ?? '').trim();
        final topic = draft.topic.trim();
        if (time.isEmpty && topic.isEmpty) continue;
        if (draft.id == null) {
          await _db
              .into(_db.habitSlots)
              .insert(
                HabitSlotsCompanion.insert(
                  id: _uuid.v4(),
                  habitId: habitId,
                  weekday: draft.weekday,
                  time: Value(time.isEmpty ? null : time),
                  topic: Value(topic),
                  changedAt: Value(changedAt),
                  updatedAt: now,
                ),
              );
        } else {
          await (_db.update(
            _db.habitSlots,
          )..where((slot) => slot.id.equals(draft.id!))).write(
            HabitSlotsCompanion(
              weekday: Value(draft.weekday),
              time: Value(time.isEmpty ? null : time),
              topic: Value(topic),
              changedAt: Value(changedAt),
              updatedAt: Value(now),
              deletedAt: const Value(null),
            ),
          );
        }
      }
    });
  }

  Future<void> deleteHabit(String id) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    await _db.transaction(() async {
      await (_db.update(
        _db.habits,
      )..where((habit) => habit.id.equals(id))).write(
        HabitsCompanion(
          deletedAt: Value(now),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
      await (_db.update(
        _db.habitSubtasks,
      )..where((subtask) => subtask.habitId.equals(id))).write(
        HabitSubtasksCompanion(
          deletedAt: Value(now),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
      await (_db.update(
        _db.habitSlots,
      )..where((slot) => slot.habitId.equals(id))).write(
        HabitSlotsCompanion(
          deletedAt: Value(now),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Откатывает удаление привычки и её подзадач, удалённых вместе с ней.
  Future<void> restoreHabit(String id) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    await _db.transaction(() async {
      final habit = await (_db.select(
        _db.habits,
      )..where((h) => h.id.equals(id))).getSingleOrNull();
      if (habit == null) return;
      await (_db.update(_db.habits)..where((h) => h.id.equals(id))).write(
        HabitsCompanion(
          deletedAt: const Value(null),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
      if (habit.deletedAt != null) {
        await (_db.update(
          _db.habitSubtasks,
        )..where(
            (subtask) =>
                subtask.habitId.equals(id) &
                subtask.deletedAt.equals(habit.deletedAt!),
          )).write(
          HabitSubtasksCompanion(
            deletedAt: const Value(null),
            changedAt: Value(changedAt),
            updatedAt: Value(now),
          ),
        );
        await (_db.update(
          _db.habitSlots,
        )..where(
            (slot) =>
                slot.habitId.equals(id) &
                slot.deletedAt.equals(habit.deletedAt!),
          )).write(
          HabitSlotsCompanion(
            deletedAt: const Value(null),
            changedAt: Value(changedAt),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  /// Отметка значения за день. Переходы «выполнено ↔ не выполнено»
  /// дают/откатывают локальные XP.
  Future<void> setValue(String habitId, String day, double value) async {
    final habit = await (_db.select(
      _db.habits,
    )..where((habit) => habit.id.equals(habitId))).getSingleOrNull();
    final oldLog = await (_db.select(
      _db.habitLogs,
    )..where(
        (log) => log.id.equals(logId(habitId, day)) & log.deletedAt.isNull(),
      )).getSingleOrNull();
    final wasCompleted = habit != null && isCompleted(habit, oldLog);
    if (value <= 0) {
      await clearLog(habitId, day);
      if (wasCompleted) await hooks?.record('habit', habitId, undo: true);
      return;
    }
    await _upsertLog(habitId, day, LogStatus.done, value);
    final completed =
        habit != null &&
        isCompleted(
          habit,
          HabitLog(
            id: logId(habitId, day),
            habitId: habitId,
            day: day,
            status: LogStatus.done,
            value: value,
            changedAt: 0,
            updatedAt: DateTime.now(),
          ),
        );
    if (completed && !wasCompleted) {
      await hooks?.record('habit', habitId);
    } else if (!completed && wasCompleted) {
      await hooks?.record('habit', habitId, undo: true);
    }
  }

  Future<bool> setFrozen(
    Habit habit,
    String day, {
    required bool frozen,
    int limitPerWeek = 1,
  }) async {
    if (!frozen) {
      await clearLog(habit.id, day);
      return true;
    }
    final logs = await logsForHabit(habit.id);
    if (!canFreeze(
      habit,
      logs,
      parseDayKey(day),
      limitPerWeek: limitPerWeek,
    )) {
      return false;
    }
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
    final subtasks = await (_db.select(
      _db.habitSubtasks,
    )..where((subtask) => subtask.changedAt.isBiggerThanValue(sinceMs))).get();
    final slots = await (_db.select(
      _db.habitSlots,
    )..where((slot) => slot.changedAt.isBiggerThanValue(sinceMs))).get();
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
      for (final subtask in subtasks)
        SyncChange(
          table: 'habit_subtasks',
          id: subtask.id,
          changedAt: subtask.changedAt,
          deleted: subtask.deletedAt != null,
          data: {
            'id': subtask.id,
            'habitId': subtask.habitId,
            'title': subtask.title,
            'done': subtask.done,
            'sortOrder': subtask.sortOrder,
          },
        ),
      for (final slot in slots)
        SyncChange(
          table: 'habit_slots',
          id: slot.id,
          changedAt: slot.changedAt,
          deleted: slot.deletedAt != null,
          data: {
            'id': slot.id,
            'habitId': slot.habitId,
            'weekday': slot.weekday,
            'time': slot.time,
            'topic': slot.topic,
          },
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
        } else if (change.table == 'habit_subtasks') {
          await _applySubtask(change);
        } else if (change.table == 'habit_slots') {
          await _applySlot(change);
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
            name: Value(data['name'] as String? ?? existing?.name ?? ''),
            kind: Value(
              HabitKind.values.byName(
                data['kind'] as String? ??
                    existing?.kind.name ??
                    HabitKind.check.name,
              ),
            ),
            target: Value(
              (data['target'] as num?)?.toDouble() ?? existing?.target ?? 1,
            ),
            minTarget: Value(
              data.containsKey('minTarget')
                  ? (data['minTarget'] as num?)?.toDouble()
                  : existing?.minTarget,
            ),
            maxTarget: Value(
              data.containsKey('maxTarget')
                  ? (data['maxTarget'] as num?)?.toDouble()
                  : existing?.maxTarget,
            ),
            difficulty: Value(
              data['difficulty'] as String? ?? existing?.difficulty ?? 'norm',
            ),
            unit: Value(data['unit'] as String? ?? existing?.unit ?? ''),
            scheduleKind: Value(
              ScheduleKind.values.byName(
                data['scheduleKind'] as String? ??
                    existing?.scheduleKind.name ??
                    ScheduleKind.daily.name,
              ),
            ),
            weekdays: Value(
              data['weekdays'] as int? ?? existing?.weekdays ?? 127,
            ),
            timesPerWeek: Value(
              data['timesPerWeek'] as int? ?? existing?.timesPerWeek ?? 3,
            ),
            color: Value(
              data['color'] as int? ?? existing?.color ?? 0xFF7C9BFF,
            ),
            createdDay: Value(
              data['createdDay'] as String? ??
                  existing?.createdDay ??
                  dayKey(changedAt),
            ),
            description: Value(
              data['description'] as String? ?? existing?.description ?? '',
            ),
            reminderTime: Value(
              data.containsKey('reminderTime')
                  ? data['reminderTime'] as String?
                  : existing?.reminderTime,
            ),
            blocksJson: Value(
              data['blocksJson'] as String? ?? existing?.blocksJson,
            ),
            folder: Value(
              data['folder'] as String? ?? existing?.folder ?? 'personal',
            ),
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
            habitId: Value(
              data['habitId'] as String? ?? existing?.habitId ?? '',
            ),
            day: Value(
              data['day'] as String? ?? existing?.day ?? dayKey(changedAt),
            ),
            status: Value(
              LogStatus.values.byName(
                data['status'] as String? ??
                    existing?.status.name ??
                    LogStatus.done.name,
              ),
            ),
            value: Value(
              (data['value'] as num?)?.toDouble() ?? existing?.value ?? 0,
            ),
            changedAt: Value(change.changedAt),
            updatedAt: Value(changedAt),
            deletedAt: Value(change.deleted ? changedAt : null),
          ),
        );
  }

  Future<void> _applySubtask(SyncChange change) async {
    final existing = await (_db.select(
      _db.habitSubtasks,
    )..where((subtask) => subtask.id.equals(change.id))).getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db
        .into(_db.habitSubtasks)
        .insertOnConflictUpdate(
          HabitSubtasksCompanion(
            id: Value(change.id),
            habitId: Value(
              data['habitId'] as String? ?? existing?.habitId ?? '',
            ),
            title: Value(data['title'] as String? ?? existing?.title ?? ''),
            done: Value(data['done'] as bool? ?? existing?.done ?? false),
            sortOrder: Value(
              data['sortOrder'] as int? ?? existing?.sortOrder ?? 0,
            ),
            changedAt: Value(change.changedAt),
            updatedAt: Value(changedAt),
            deletedAt: Value(change.deleted ? changedAt : null),
          ),
        );
  }

  Future<void> _applySlot(SyncChange change) async {
    final existing = await (_db.select(
      _db.habitSlots,
    )..where((slot) => slot.id.equals(change.id))).getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db
        .into(_db.habitSlots)
        .insertOnConflictUpdate(
          HabitSlotsCompanion(
            id: Value(change.id),
            habitId: Value(data['habitId'] as String? ?? existing?.habitId ?? ''),
            weekday: Value(
              (data['weekday'] as num?)?.toInt() ?? existing?.weekday ?? 1,
            ),
            time: Value(data.containsKey('time')
                ? data['time'] as String?
                : existing?.time),
            topic: Value(data['topic'] as String? ?? existing?.topic ?? ''),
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
    'minTarget': habit.minTarget,
    'maxTarget': habit.maxTarget,
    'difficulty': habit.difficulty,
    'unit': habit.unit,
    'scheduleKind': habit.scheduleKind.name,
    'weekdays': habit.weekdays,
    'timesPerWeek': habit.timesPerWeek,
    'color': habit.color,
    'createdDay': habit.createdDay,
    'description': habit.description,
    'reminderTime': habit.reminderTime,
    'folder': habit.folder,
    'blocksJson': habit.blocksJson,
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
