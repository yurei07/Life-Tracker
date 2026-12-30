import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/data/goal_repository.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'цели и заметки без новых полей получают значения по умолчанию',
    () async {
      final goals = GoalRepository(db);
      final notes = NoteRepository(db);
      await goals.applyChanges([
        SyncChange(
          table: 'goals',
          id: 'g-old',
          changedAt: 1000,
          deleted: false,
          data: {'title': 'Старая цель'},
        ),
        SyncChange(
          table: 'goals',
          id: 'g-dream',
          changedAt: 2000,
          deleted: false,
          data: {'title': 'Мечта', 'category': 'dream'},
        ),
      ]);
      await notes.applyChanges([
        SyncChange(
          table: 'notes',
          id: 'n-old',
          changedAt: 1000,
          deleted: false,
          data: {'title': 'Старая заметка', 'body': 'текст'},
        ),
        SyncChange(
          table: 'notes',
          id: 'n-journal',
          changedAt: 2000,
          deleted: false,
          data: {'title': 'День', 'body': '', 'folder': 'journal'},
        ),
      ]);

      final goalData = {
        for (final c in await goals.changesSince(0)) c.id: c.data,
      };
      final noteData = {
        for (final c in await notes.changesSince(0)) c.id: c.data,
      };
      expect(goalData['g-old']?['category'], 'year');
      expect(goalData['g-dream']?['category'], 'dream');
      expect(noteData['n-old']?['folder'], 'ideas');
      expect(noteData['n-journal']?['folder'], 'journal');
    },
  );

  test(
    'дата выполнения задачи уходит в синхронизацию и не сбрасывается',
    () async {
      final tasks = TaskRepository(db);
      await tasks.applyChanges([
        SyncChange(
          table: 'tasks',
          id: 't1',
          changedAt: 1000,
          deleted: false,
          data: {'title': 'Задача', 'done': true, 'completedAt': 5000},
        ),
      ]);
      await tasks.applyChanges([
        SyncChange(
          table: 'tasks',
          id: 't1',
          changedAt: 2000,
          deleted: false,
          data: {'title': 'Задача', 'done': true},
        ),
      ]);

      final task = (await tasks.changesSince(0))
          .firstWhere((c) => c.id == 't1');
      expect(task.data['completedAt'], 5000);
    },
  );

  test(
    'привычки: старый payload без порогов и новый с порогами сложности',
    () async {
      final habits = HabitRepository(db);
      await habits.applyChanges([
        SyncChange(
          table: 'habits',
          id: 'h-old',
          changedAt: 1000,
          deleted: false,
          data: {'name': 'Старая', 'kind': 'count', 'target': 20},
        ),
        SyncChange(
          table: 'habits',
          id: 'h-new',
          changedAt: 2000,
          deleted: false,
          data: {
            'name': 'Новая',
            'kind': 'count',
            'target': 20,
            'minTarget': 10,
            'maxTarget': 30,
            'difficulty': 'min',
          },
        ),
      ]);

      final rows = {
        for (final habit in await habits.watchHabits().first) habit.id: habit,
      };
      expect(rows['h-old']!.difficulty, 'norm');
      expect(rows['h-old']!.minTarget, isNull);
      expect(rows['h-old']!.maxTarget, isNull);
      expect(rows['h-new']!.difficulty, 'min');
      expect(rows['h-new']!.minTarget, 10);
      expect(rows['h-new']!.maxTarget, 30);

      final data = {
        for (final change in await habits.changesSince(0)) change.id: change.data,
      };
      expect(data['h-old']?['difficulty'], 'norm');
      expect(data['h-new']?['minTarget'], 10);
      expect(data['h-new']?['maxTarget'], 30);
    },
  );
}
