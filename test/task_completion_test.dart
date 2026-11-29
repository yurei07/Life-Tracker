import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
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

  test('повторяющаяся задача создаёт следующую после завершения', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TaskRepository(db);
    final today = dayOf(DateTime.now());
    final due = addDays(today, -2); // просроченная повторяющаяся задача

    final id = await repo.addTask(
      'Полить цветы',
      dueDay: dayKey(due),
      repeatEveryDays: 7,
    );
    await repo.setDone(id, true);

    final tasks = (await repo.watchTasks().first).toList();
    final original = tasks.singleWhere((task) => task.id == id);
    final spawned = tasks.singleWhere(
      (task) => task.id != id && task.title == 'Полить цветы',
    );
    expect(original.done, isTrue);
    expect(spawned.done, isFalse);
    expect(spawned.repeatEveryDays, 7);
    // следующий срок должен быть в будущем
    expect(parseDayKey(spawned.dueDay!).isAfter(today), isTrue);
  });

  test('обычная задача не создаёт следующей', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = TaskRepository(db);
    final id = await repo.addTask('Разовая задача');
    await repo.setDone(id, true);
    expect((await repo.watchTasks().first).length, 1);
  });

}
