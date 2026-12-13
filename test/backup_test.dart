import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/backup/backup_service.dart';
import 'package:life_tracker/features/calendar/data/calendar_repository.dart';
import 'package:life_tracker/features/checkin/data/day_entry_repository.dart';
import 'package:life_tracker/features/goals/data/goal_repository.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

const _draft = HabitDraft(
  name: 'Зарядка',
  kind: HabitKind.check,
  target: 1,
  unit: '',
  schedule: ScheduleKind.daily,
  weekdays: 0x7F,
  timesPerWeek: 3,
  color: 0xFF2E7D6B,
);

void main() {
  late AppDatabase db;
  late HabitRepository habits;
  late TaskRepository tasks;
  late NoteRepository notes;
  late CalendarRepository events;
  late GoalRepository goals;
  late DayEntryRepository checkins;
  late BackupService backup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habits = HabitRepository(db);
    tasks = TaskRepository(db);
    notes = NoteRepository(db);
    events = CalendarRepository(db);
    goals = GoalRepository(db);
    checkins = DayEntryRepository(db);
    backup = BackupService(
      repositories: [habits, tasks, notes, events, goals, checkins],
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('экспорт содержит все таблицы и валидный формат', () async {
    await habits.createHabit(_draft);
    await tasks.addTask('Задача');
    await notes.addNote(title: 'Заметка', body: 'Текст');
    await events.addEvent(title: 'Событие', date: '2026-10-26');
    await goals.addGoal(title: 'Цель', target: 10, unit: 'шт');
    await checkins.saveEntry(day: '2026-10-26', mood: 4, sleepHours: 7);

    final data = await backup.export();
    expect(data['format'], 'life-tracker-backup');
    expect(data['version'], 1);
    final changes = data['changes'] as List<dynamic>;
    final tables = changes.map((c) => (c as Map)['table']).toSet();
    expect(
      tables,
      containsAll([
        'habits',
        'tasks',
        'notes',
        'calendar_events',
        'goals',
        'day_entries',
      ]),
    );
  });

  test('копия восстанавливается в пустую базу целиком', () async {
    final habitId = await habits.createHabit(_draft);
    await habits.setValue(habitId, '2026-10-26', 1);
    await habits.saveSubtasks(habitId, const [
      HabitSubtaskDraft(title: 'Разминка'),
    ]);
    final taskId = await tasks.addTask(
      'Полить цветы',
      dueDay: '2026-10-26',
      reminderMinutes: 30,
      repeatEveryDays: 7,
    );
    await tasks.setDone(taskId, true);
    await notes.addNote(title: 'Идея', body: 'Новая фича');

    final data = await backup.export();

    final restoredDb = AppDatabase(NativeDatabase.memory());
    addTearDown(restoredDb.close);
    final restored = BackupService(
      repositories: [
        HabitRepository(restoredDb),
        TaskRepository(restoredDb),
        NoteRepository(restoredDb),
        CalendarRepository(restoredDb),
        GoalRepository(restoredDb),
        DayEntryRepository(restoredDb),
      ],
    );
    final result = await restored.import(data);
    expect(result.applied, (data['changes'] as List).length);

    final restoredHabits = HabitRepository(restoredDb);
    final habit = (await restoredHabits.watchHabits().first).single;
    expect(habit.name, 'Зарядка');
    expect(await restoredHabits.logsForHabit(habit.id), hasLength(1));
    expect(await restoredHabits.subtasksForHabit(habit.id), hasLength(1));

    final restoredTasks = TaskRepository(restoredDb);
    final restoredTaskList = await restoredTasks.watchTasks().first;
    // Завершённая повторяющаяся задача порождает следующий экземпляр.
    expect(restoredTaskList, hasLength(2));
    final done = restoredTaskList.singleWhere((task) => task.done);
    expect(done.title, 'Полить цветы');
    expect(done.reminderMinutes, 30);
    expect(done.repeatEveryDays, 7);
    expect(
      restoredTaskList.every((task) => task.title == done.title),
      isTrue,
    );

    final restoredNotes = NoteRepository(restoredDb);
    final restoredNoteList = await restoredNotes.watchNotes().first;
    expect(restoredNoteList, hasLength(1));
    expect(restoredNoteList.single.title, 'Идея');
  });

  test('импорт не затирает более свежие локальные правки', () async {
    final id = await habits.createHabit(_draft);
    final data = await backup.export();

    // Локальное изменение произошло позже экспорта — должно победить.
    await habits.updateHabit(id, const HabitDraft(name: 'Новое имя',
      kind: HabitKind.check,
      target: 1,
      unit: '',
      schedule: ScheduleKind.daily,
      weekdays: 0x7F,
      timesPerWeek: 3,
      color: 0xFF2E7D6B,
    ));

    await backup.import(data);
    final habit = (await habits.watchHabits().first).single;
    expect(habit.name, 'Новое имя');
  });

  test('чужой файл и данные из будущей версии отклоняются', () async {
    expect(
      () => backup.import({'format': 'something-else', 'version': 1}),
      throwsA(
        isA<BackupException>().having(
          (e) => e.code,
          'code',
          BackupErrorCode.notBackup,
        ),
      ),
    );
    expect(
      () => backup.import({
        'format': 'life-tracker-backup',
        'version': 99,
        'changes': const <dynamic>[],
      }),
      throwsA(
        isA<BackupException>().having(
          (e) => e.code,
          'code',
          BackupErrorCode.unsupportedVersion,
        ),
      ),
    );
    expect(
      () => backup.import({
        'format': 'life-tracker-backup',
        'version': 1,
        'changes': 'не список',
      }),
      throwsA(isA<BackupException>()),
    );
  });

  test('битая запись в копии отклоняется, а не роняет импорт', () async {
    expect(
      () => backup.import({
        'format': 'life-tracker-backup',
        'version': 1,
        'changes': [
          {'table': 'habits'}, // нет id/changedAt/data
        ],
      }),
      throwsA(
        isA<BackupException>().having(
          (e) => e.code,
          'code',
          BackupErrorCode.notBackup,
        ),
      ),
    );
  });
}
