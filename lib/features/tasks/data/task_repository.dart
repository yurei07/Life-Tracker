import 'package:drift/drift.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/notifications/reminder_entries.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/sync/syncable.dart';
import 'package:uuid/uuid.dart';

class TaskDraft {
  const TaskDraft({
    required this.title,
    this.notes = '',
    this.dueDay,
    this.dueTime,
    this.priority = 'medium',
    this.tags = '',
    this.color = 0xFF6D9BFF,
    this.pinned = false,
    this.done = false,
    this.reminderMinutes = -2,
    this.reminderRepeat = 'once',
    this.repeatEveryDays,
    this.goalId,
    this.reminders,
  });

  final String title;
  final String notes;
  final String? dueDay;
  final String? dueTime;
  final String priority;
  final String tags;
  final int color;
  final bool pinned;
  final bool done;
  final int reminderMinutes;

  /// Повтор напоминания: 'once' | 'daily' | 'weekdays' | 'weekends' |
  /// 'days:<маска дней недели>' | 'interval:<минуты>'.
  final String reminderRepeat;

  /// Повторять задачу каждые N дней после завершения.
  final int? repeatEveryDays;

  /// Привязка к цели (null — без цели).
  final String? goalId;

  /// Список напоминаний; null — старый формат одного напоминания.
  final List<ReminderEntry>? reminders;
}

class TaskSubtaskDraft {
  const TaskSubtaskDraft({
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

class TaskRepository implements Syncable {
  TaskRepository(this._db, {this.hooks});

  final AppDatabase _db;

  /// Локальные XP за действия пользователя; в тестах не передаётся.
  final XpHooks? hooks;
  static const _uuid = Uuid();

  Stream<List<Task>> watchTasks() {
    final query = _db.select(_db.tasks)
      ..where((task) => task.deletedAt.isNull())
      ..orderBy([
        (task) => OrderingTerm.desc(task.pinned),
        (task) => OrderingTerm.asc(task.done),
        (task) => OrderingTerm.asc(task.dueDay),
      ]);
    return query.watch();
  }

  Stream<List<TaskSubtask>> watchSubtasks() {
    final query = _db.select(_db.taskSubtasks)
      ..where((subtask) => subtask.deletedAt.isNull())
      ..orderBy([(subtask) => OrderingTerm.asc(subtask.sortOrder)]);
    return query.watch();
  }

  Future<List<TaskSubtask>> subtasksForTask(String taskId) {
    final query = _db.select(_db.taskSubtasks)
      ..where(
        (subtask) => subtask.taskId.equals(taskId) & subtask.deletedAt.isNull(),
      )
      ..orderBy([(subtask) => OrderingTerm.asc(subtask.sortOrder)]);
    return query.get();
  }

  Future<String> addTask(
    String title, {
    String? dueDay,
    String? dueTime,
    String priority = 'medium',
    String notes = '',
    String tags = '',
    int color = 0xFF6D9BFF,
    bool pinned = false,
    int reminderMinutes = -2,
    String reminderRepeat = 'once',
    int? repeatEveryDays,
    String? goalId,
    List<ReminderEntry>? reminders,
    List<TaskSubtaskDraft> subtasks = const [],
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await _db
        .into(_db.tasks)
        .insert(
          TasksCompanion.insert(
            id: id,
            title: title,
            notes: Value(notes),
            dueDay: Value(dueDay),
            dueTime: Value(dueTime),
            reminderMinutes: Value(reminderMinutes),
            reminderRepeat: Value(reminderRepeat),
            remindersJson: Value(
              encodeReminderEntries(reminders ?? const []),
            ),
            repeatEveryDays: Value(repeatEveryDays),
            goalId: Value(goalId),
            priority: Value(priority),
            tags: Value(tags),
            color: Value(color),
            pinned: Value(pinned),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
          ),
        );
    if (subtasks.isNotEmpty) await saveSubtasks(id, subtasks);
    return id;
  }

  Future<void> updateTask(
    String id,
    TaskDraft draft, {
    List<TaskSubtaskDraft>? subtasks,
  }) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.tasks,
      )..where((task) => task.id.equals(id))).getSingleOrNull();
      final DateTime? completedAt = !draft.done
          ? null
          : existing?.done == true
          ? existing?.completedAt ?? now
          : now;
      await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
        TasksCompanion(
          title: Value(draft.title),
          notes: Value(draft.notes),
          reminderMinutes: Value(draft.reminderMinutes),
          reminderRepeat: Value(draft.reminderRepeat),
          repeatEveryDays: Value(draft.repeatEveryDays),
          remindersJson: Value(
            draft.reminders == null
                ? existing?.remindersJson
                : encodeReminderEntries(draft.reminders!),
          ),
          goalId: Value(draft.goalId),
          dueDay: Value(draft.dueDay),
          dueTime: Value(draft.dueTime),
          priority: Value(draft.priority),
          tags: Value(draft.tags),
          color: Value(draft.color),
          pinned: Value(draft.pinned),
          done: Value(draft.done),
          completedAt: Value(completedAt),
          changedAt: Value(now.millisecondsSinceEpoch),
          updatedAt: Value(now),
        ),
      );
      if (existing != null && existing.done != draft.done) {
        await hooks?.record('task', id, undo: !draft.done);
      }
      if (subtasks != null) await saveSubtasks(id, subtasks);
      if (!existing!.done && draft.done && draft.repeatEveryDays != null) {
        final fresh = await (_db.select(
          _db.tasks,
        )..where((task) => task.id.equals(id))).getSingleOrNull();
        if (fresh != null) await _spawnNextRecurring(fresh, now);
      }
    });
  }

  Future<void> saveSubtasks(
    String taskId,
    List<TaskSubtaskDraft> drafts,
  ) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    final existing = await subtasksForTask(taskId);
    final retained = drafts
        .map((draft) => draft.id)
        .whereType<String>()
        .toSet();
    await _db.transaction(() async {
      for (final old in existing) {
        if (retained.contains(old.id)) continue;
        await (_db.update(
          _db.taskSubtasks,
        )..where((subtask) => subtask.id.equals(old.id))).write(
          TaskSubtasksCompanion(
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
              .into(_db.taskSubtasks)
              .insert(
                TaskSubtasksCompanion.insert(
                  id: _uuid.v4(),
                  taskId: taskId,
                  title: draft.title.trim(),
                  done: Value(draft.done),
                  sortOrder: Value(index),
                  changedAt: Value(changedAt),
                  updatedAt: now,
                ),
              );
        } else {
          await (_db.update(
            _db.taskSubtasks,
          )..where((subtask) => subtask.id.equals(draft.id!))).write(
            TaskSubtasksCompanion(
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
      _db.taskSubtasks,
    )..where((subtask) => subtask.id.equals(id))).write(
      TaskSubtasksCompanion(
        done: Value(done),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
    await hooks?.record('subtask', id, undo: !done);
  }

  /// Быстрое включение/выключение напоминания у задачи
  /// (в выключенном состоянии повтор сохраняется в БД).
  Future<void> setReminderEnabled(String id, bool enabled) async {
    final now = DateTime.now();
    await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
      TasksCompanion(
        reminderMinutes: Value(enabled ? -2 : -1),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  /// Переносит задачу на другой день (например, «перенести на сегодня»).
  Future<void> moveTaskToDay(String id, String dueDay) async {
    final now = DateTime.now();
    await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
      TasksCompanion(
        dueDay: Value(dueDay),
        changedAt: Value(now.millisecondsSinceEpoch),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setDone(String id, bool done) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.tasks,
      )..where((task) => task.id.equals(id))).getSingleOrNull();
      if (existing == null) return;
      await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
        TasksCompanion(
          done: Value(done),
          completedAt: Value(done ? now : null),
          changedAt: Value(now.millisecondsSinceEpoch),
          updatedAt: Value(now),
        ),
      );
      await hooks?.record('task', id, undo: !done);
      if (done && !existing.done && existing.repeatEveryDays != null) {
        await _spawnNextRecurring(existing, now);
      }
    });
  }

  /// Создаёт следующий экземпляр повторяющейся задачи после завершения.
  Future<void> _spawnNextRecurring(Task task, DateTime now) async {
    final interval = task.repeatEveryDays ?? 0;
    if (interval <= 0) return;
    var base = task.dueDay != null ? parseDayKey(task.dueDay!) : dayOf(now);
    var nextDue = addDays(base, interval);
    final today = dayOf(now);
    while (!nextDue.isAfter(today)) {
      nextDue = addDays(nextDue, interval);
    }
    final newId = _uuid.v4();
    await _db
        .into(_db.tasks)
        .insert(
          TasksCompanion.insert(
            id: newId,
            title: task.title,
            notes: Value(task.notes),
            dueDay: Value(dayKey(nextDue)),
            dueTime: Value(task.dueTime),
            reminderMinutes: Value(task.reminderMinutes),
            reminderRepeat: Value(task.reminderRepeat),
            repeatEveryDays: Value(task.repeatEveryDays),
            goalId: Value(task.goalId),
            priority: Value(task.priority),
            tags: Value(task.tags),
            color: Value(task.color),
            pinned: Value(task.pinned),
            changedAt: Value(now.millisecondsSinceEpoch),
            updatedAt: now,
          ),
        );
    // Подзадачи копируются заново, неотмеченными.
    final subtasks = await subtasksForTask(task.id);
    if (subtasks.isNotEmpty) {
      await saveSubtasks(
        newId,
        [
          for (final subtask in subtasks)
            TaskSubtaskDraft(
              title: subtask.title,
              sortOrder: subtask.sortOrder,
            ),
        ],
      );
    }
  }

  Future<void> deleteTask(String id) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    await _db.transaction(() async {
      await (_db.update(_db.tasks)..where((task) => task.id.equals(id))).write(
        TasksCompanion(
          deletedAt: Value(now),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
      await (_db.update(
        _db.taskSubtasks,
      )..where((subtask) => subtask.taskId.equals(id))).write(
        TaskSubtasksCompanion(
          deletedAt: Value(now),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Откатывает удаление задачи и её подзадач, удалённых вместе с ней.
  Future<void> restoreTask(String id) async {
    final now = DateTime.now();
    final changedAt = now.millisecondsSinceEpoch;
    await _db.transaction(() async {
      final task = await (_db.select(
        _db.tasks,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (task == null) return;
      await (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          deletedAt: const Value(null),
          changedAt: Value(changedAt),
          updatedAt: Value(now),
        ),
      );
      if (task.deletedAt != null) {
        await (_db.update(
          _db.taskSubtasks,
        )..where(
            (subtask) =>
                subtask.taskId.equals(id) &
                subtask.deletedAt.equals(task.deletedAt!),
          )).write(
          TaskSubtasksCompanion(
            deletedAt: const Value(null),
            changedAt: Value(changedAt),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  @override
  Future<List<SyncChange>> changesSince(int sinceMs) async {
    final rows = await (_db.select(
      _db.tasks,
    )..where((task) => task.changedAt.isBiggerThanValue(sinceMs))).get();
    final subtasks = await (_db.select(
      _db.taskSubtasks,
    )..where((subtask) => subtask.changedAt.isBiggerThanValue(sinceMs))).get();
    return [
      for (final task in rows)
        SyncChange(
          table: 'tasks',
          id: task.id,
          changedAt: task.changedAt,
          deleted: task.deletedAt != null,
          data: {
            'id': task.id,
            'title': task.title,
            'notes': task.notes,
            'dueDay': task.dueDay,
            'dueTime': task.dueTime,
            'priority': task.priority,
            'tags': task.tags,
            'color': task.color,
            'pinned': task.pinned,
            'done': task.done,
            'completedAt': task.completedAt?.millisecondsSinceEpoch,
            'reminderMinutes': task.reminderMinutes,
            'reminderRepeat': task.reminderRepeat,
            'remindersJson': task.remindersJson,
            'repeatEveryDays': task.repeatEveryDays,
            'goalId': task.goalId,
          },
        ),
      for (final subtask in subtasks)
        SyncChange(
          table: 'task_subtasks',
          id: subtask.id,
          changedAt: subtask.changedAt,
          deleted: subtask.deletedAt != null,
          data: {
            'id': subtask.id,
            'taskId': subtask.taskId,
            'title': subtask.title,
            'done': subtask.done,
            'sortOrder': subtask.sortOrder,
          },
        ),
    ];
  }

  @override
  Future<void> applyChanges(List<SyncChange> changes) {
    return _db.transaction(() async {
      for (final change in changes) {
        if (change.table == 'tasks') {
          await _applyTask(change);
        } else if (change.table == 'task_subtasks') {
          await _applySubtask(change);
        }
      }
    });
  }

  Future<void> _applyTask(SyncChange change) async {
    final existing = await (_db.select(
      _db.tasks,
    )..where((task) => task.id.equals(change.id))).getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db
        .into(_db.tasks)
        .insertOnConflictUpdate(
          TasksCompanion(
            id: Value(change.id),
            title: Value(data['title'] as String? ?? existing?.title ?? ''),
            notes: Value(data['notes'] as String? ?? existing?.notes ?? ''),
            dueDay: Value(data['dueDay'] as String?),
            dueTime: Value(data['dueTime'] as String?),
            priority: Value(
              data['priority'] as String? ?? existing?.priority ?? 'medium',
            ),
            tags: Value(data['tags'] as String? ?? existing?.tags ?? ''),
            color: Value(
              data['color'] as int? ?? existing?.color ?? 0xFF6D9BFF,
            ),
            pinned: Value(data['pinned'] as bool? ?? existing?.pinned ?? false),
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
            repeatEveryDays: Value(
              (data['repeatEveryDays'] as num?)?.toInt() ??
                  existing?.repeatEveryDays,
            ),
            goalId: Value(
              data.containsKey('goalId')
                  ? data['goalId'] as String?
                  : existing?.goalId,
            ),
            done: Value(data['done'] as bool? ?? existing?.done ?? false),
            completedAt: Value(
              data.containsKey('completedAt')
                  ? _millisToDate(data['completedAt'])
                  : existing?.completedAt,
            ),
            changedAt: Value(change.changedAt),
            updatedAt: Value(changedAt),
            deletedAt: Value(change.deleted ? changedAt : null),
          ),
        );
  }

  Future<void> _applySubtask(SyncChange change) async {
    final existing = await (_db.select(
      _db.taskSubtasks,
    )..where((subtask) => subtask.id.equals(change.id))).getSingleOrNull();
    if (existing != null && existing.changedAt >= change.changedAt) return;

    final data = change.data;
    final changedAt = DateTime.fromMillisecondsSinceEpoch(change.changedAt);
    await _db
        .into(_db.taskSubtasks)
        .insertOnConflictUpdate(
          TaskSubtasksCompanion(
            id: Value(change.id),
            taskId: Value(data['taskId'] as String? ?? existing?.taskId ?? ''),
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
}

DateTime? _millisToDate(Object? value) =>
    value is num ? DateTime.fromMillisecondsSinceEpoch(value.toInt()) : null;
