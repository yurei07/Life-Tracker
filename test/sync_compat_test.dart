import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/data/goal_repository.dart';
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
}
