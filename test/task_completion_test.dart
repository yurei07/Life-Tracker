import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

void main() {
  test('задача, закрытая через форму, получает дату выполнения', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TaskRepository(db);
    final id = await repo.addTask('Купить молоко');

    await repo.updateTask(
      id,
      const TaskDraft(title: 'Купить молоко', done: true),
    );
    final done = (await repo.watchTasks().first).single;
    expect(done.done, isTrue);
    expect(done.completedAt, isNotNull);

    await repo.updateTask(id, const TaskDraft(title: 'Купить молоко'));
    final reopened = (await repo.watchTasks().first).single;
    expect(reopened.done, isFalse);
    expect(reopened.completedAt, isNull);
  });

  test('история учитывает задачи без даты выполнения', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TaskRepository(db);
    final id = await repo.addTask('Старая задача');
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await (db.update(db.tasks)..where((task) => task.id.equals(id))).write(
      TasksCompanion(done: const Value(true), updatedAt: Value(yesterday)),
    );

    final task = (await repo.watchTasks().first).single;
    final summary = buildDaySummary(
      day: yesterday,
      habits: const [],
      logs: const [],
      tasks: [task],
      notes: const [],
      goals: const [],
    );
    expect(summary.doneTasks, hasLength(1));
  });
}
