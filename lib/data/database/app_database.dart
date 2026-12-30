import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

enum HabitKind { check, count }

enum ScheduleKind { daily, weekdays, weekly }

enum LogStatus { done, frozen }

@DataClassName('Habit')
class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => textEnum<HabitKind>()();
  RealColumn get target => real().withDefault(const Constant(1))();
  TextColumn get unit => text().withDefault(const Constant(''))();
  // Сложность Мин/Норм/Макс: null-пороги приравниваются к target.
  RealColumn get minTarget => real().nullable()();
  RealColumn get maxTarget => real().nullable()();
  TextColumn get difficulty => text().withDefault(const Constant('norm'))();
  TextColumn get scheduleKind => textEnum<ScheduleKind>()();
  IntColumn get weekdays => integer().withDefault(const Constant(127))();
  IntColumn get timesPerWeek => integer().withDefault(const Constant(3))();
  IntColumn get color => integer()();
  TextColumn get createdDay => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get blocksJson => text().nullable()();
  TextColumn get reminderTime => text().nullable()();
  TextColumn get folder => text().withDefault(const Constant('personal'))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitSubtask')
class HabitSubtasks extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text()();
  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Под-расписание привычки: что и когда делать в конкретный день недели,
/// например «понедельник 15:00 — грамматика», «вторник 18:00 — слова».
@DataClassName('HabitSlot')
class HabitSlots extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text()();
  IntColumn get weekday => integer()(); // 1 = понедельник, 7 = воскресенье
  TextColumn get time => text().nullable()(); // '15:00'
  TextColumn get topic => text().withDefault(const Constant(''))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitLog')
class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text()();
  TextColumn get day => text()();
  TextColumn get status => textEnum<LogStatus>()();
  RealColumn get value => real().withDefault(const Constant(0))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Goal')
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get icon => text().withDefault(const Constant('flag'))();
  IntColumn get color => integer().withDefault(const Constant(0xFF7C9BFF))();
  RealColumn get progress => real().withDefault(const Constant(0))();
  RealColumn get target => real().withDefault(const Constant(100))();
  TextColumn get unit => text().withDefault(const Constant('%'))();
  TextColumn get category => text().withDefault(const Constant('year'))();
  TextColumn get dueDay => text().nullable()();
  TextColumn get blocksJson => text().nullable()();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TaskSubtask')
class TaskSubtasks extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text()();
  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Task')
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get dueDay => text().nullable()();
  TextColumn get dueTime => text().nullable()();
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  TextColumn get tags => text().withDefault(const Constant(''))();
  IntColumn get color => integer().withDefault(const Constant(0xFF6D9BFF))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get reminderMinutes => integer().withDefault(const Constant(-2))();
  TextColumn get reminderRepeat => text().withDefault(const Constant('once'))();

  /// Список напоминаний задачи (JSON, см. ReminderEntry).
  /// null — старый формат с одним напоминанием (reminderMinutes).
  TextColumn get remindersJson => text().nullable()();
  IntColumn get repeatEveryDays => integer().nullable()();
  TextColumn get goalId => text().nullable()();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Note')
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get photoId => text().nullable()();
  TextColumn get blocksJson => text().nullable()();
  TextColumn get tags => text().withDefault(const Constant(''))();
  TextColumn get icon => text().withDefault(const Constant('sticky_note_2'))();
  TextColumn get folder => text().withDefault(const Constant('ideas'))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();

  /// Привязка заметки к цели/задаче — для будущего графа связей.
  TextColumn get linkedGoalId => text().nullable()();
  TextColumn get linkedTaskId => text().nullable()();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CalendarEvent')
class CalendarEvents extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get date => text()();
  TextColumn get time => text().nullable()();
  IntColumn get reminderMinutes => integer().withDefault(const Constant(-2))();
  TextColumn get reminderRepeat => text().withDefault(const Constant('once'))();

  /// Список напоминаний события (JSON, см. ReminderEntry).
  /// null — старый формат с одним напоминанием (reminderMinutes).
  TextColumn get remindersJson => text().nullable()();
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  IntColumn get color => integer().withDefault(const Constant(0xFF6D9BFF))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Локальный журнал XP: начисления и штрафы. Таблица НЕ синхронизируется —
/// прокачка живёт на устройстве (как и настройка главной).
@DataClassName('XpEvent')
class XpEvents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// День в формате YYYY-MM-DD (логический день записи).
  TextColumn get day => text()();

  /// 'task' | 'task_undo' | 'subtask' | 'subtask_undo' | 'habit' |
  /// 'habit_undo' | 'milestone' | 'milestone_undo' | 'goal' | 'goal_undo' |
  /// 'penalty' | 'shield' | 'rest'.
  TextColumn get kind => text()();
  IntColumn get delta => integer()();
  TextColumn get targetId => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Ежедневный чек-ин: настроение, энергия, сон и короткая заметка дня.
/// Идентификатор — ключ дня, запись одна на день.
@DataClassName('DayEntry')
class DayEntries extends Table {
  TextColumn get id => text()();
  TextColumn get day => text()();
  IntColumn get mood => integer().nullable()(); // 1..5
  IntColumn get energy => integer().nullable()(); // 1..5
  RealColumn get sleepHours => real().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get changedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Habits,
    HabitLogs,
    HabitSubtasks,
    HabitSlots,
    Tasks,
    TaskSubtasks,
    Notes,
    CalendarEvents,
    Goals,
    DayEntries,
    XpEvents,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.open()
    : super(
        driftDatabase(
          name: 'life_tracker',
          native: DriftNativeOptions(
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
      );

  @override
  int get schemaVersion => 19;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      Future<void> addIfMissing(TableInfo table, GeneratedColumn column) async {
        final rows = await customSelect(
          'PRAGMA table_info(${table.actualTableName})',
        ).get();
        if (rows.any((row) => row.read<String>('name') == column.name)) {
          return;
        }
        await m.addColumn(table, column);
      }

      if (from < 2) {
        await m.addColumn(habits, habits.changedAt);
        await m.addColumn(habitLogs, habitLogs.changedAt);
        await customStatement(
          'UPDATE habits SET changed_at = updated_at * 1000',
        );
        await customStatement(
          'UPDATE habit_logs SET changed_at = updated_at * 1000',
        );
      }
      if (from < 3) {
        await m.createTable(tasks);
        await m.createTable(notes);
      }
      if (from < 4) {
        await m.createTable(calendarEvents);
        if (from >= 3) {
          await m.addColumn(tasks, tasks.dueTime);
          await m.addColumn(tasks, tasks.priority);
          await m.addColumn(tasks, tasks.tags);
        }
      }
      if (from < 5) {
        if (from >= 3) {
          await m.addColumn(tasks, tasks.notes);
          await m.addColumn(tasks, tasks.color);
          await m.addColumn(tasks, tasks.pinned);
        }
        await m.createTable(taskSubtasks);
        await m.createTable(goals);
      }
      if (from < 6 && from >= 3) {
        await m.addColumn(notes, notes.blocksJson);
        await m.addColumn(notes, notes.tags);
        await m.addColumn(notes, notes.icon);
      }
      if (from < 7) {
        await m.createTable(habitSubtasks);
        await m.addColumn(habits, habits.description);
        await m.addColumn(habits, habits.blocksJson);
      }
      if (from >= 5 && from < 8) {
        await m.addColumn(goals, goals.blocksJson);
      }
      if (from >= 4 && from < 9) {
        await m.addColumn(calendarEvents, calendarEvents.priority);
      }
      if (from < 10) {
        if (from >= 3) {
          await m.addColumn(tasks, tasks.completedAt);
          await m.addColumn(notes, notes.folder);
        }
        if (from >= 5) {
          await m.addColumn(goals, goals.category);
        }
      }
      if (from < 11) {
        await addIfMissing(habits, habits.reminderTime);
        if (from >= 3) {
          // Older v10 builds used different folder fields, so these columns
          // can be missing even though the schema version is already 10.
          await addIfMissing(tasks, tasks.completedAt);
          await addIfMissing(notes, notes.folder);
          await addIfMissing(tasks, tasks.reminderMinutes);

          final noteColumns = await customSelect('PRAGMA table_info(notes)')
              .get();
          if (noteColumns.any(
            (row) => row.read<String>('name') == 'folder_id',
          )) {
            await customStatement('''
              UPDATE notes SET folder = CASE folder_id
                WHEN 'note-journal' THEN 'journal'
                WHEN 'note-knowledge' THEN 'knowledge'
                ELSE COALESCE(folder, 'ideas')
              END
              WHERE folder_id IS NOT NULL
            ''');
          }
        }
        if (from >= 4) {
          await addIfMissing(calendarEvents, calendarEvents.reminderMinutes);
        }
        if (from >= 5) {
          await addIfMissing(goals, goals.category);

          final goalColumns = await customSelect('PRAGMA table_info(goals)')
              .get();
          if (goalColumns.any(
            (row) => row.read<String>('name') == 'folder_id',
          )) {
            await customStatement('''
              UPDATE goals SET category = CASE folder_id
                WHEN 'goal-month' THEN 'month'
                WHEN 'goal-dream' THEN 'dream'
                ELSE COALESCE(category, 'year')
              END
              WHERE folder_id IS NOT NULL
            ''');
          }
        }
      }
      if (from < 12) {
        await addIfMissing(habits, habits.folder);
      }
      if (from < 13) {
        await addIfMissing(tasks, tasks.repeatEveryDays);
      }
      if (from < 14) {
        await addIfMissing(notes, notes.pinned);
      }
      if (from < 15) {
        await m.createTable(habitSlots);
      }
      if (from < 16) {
        await m.createTable(dayEntries);
      }
      if (from < 17) {
        await addIfMissing(tasks, tasks.reminderRepeat);
        await addIfMissing(tasks, tasks.goalId);
        await addIfMissing(calendarEvents, calendarEvents.reminderRepeat);
      }
      if (from < 18) {
        await addIfMissing(tasks, tasks.remindersJson);
        await addIfMissing(calendarEvents, calendarEvents.remindersJson);
        await addIfMissing(notes, notes.linkedGoalId);
        await addIfMissing(notes, notes.linkedTaskId);
        await m.createTable(xpEvents);
      }
      if (from < 19) {
        await addIfMissing(habits, habits.minTarget);
        await addIfMissing(habits, habits.maxTarget);
        await addIfMissing(habits, habits.difficulty);
      }
    },
  );
}
