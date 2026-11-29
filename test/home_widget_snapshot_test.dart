import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/notifications/home_widget_snapshot.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  test(
    'снимок виджета считает процент дня, неделю и незавершённые задачи',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = TaskRepository(db);
      final today = dayKey(dayOf(DateTime.now()));
      final doneId = await repo.addTask('Сделано', dueDay: today);
      await repo.addTask('Осталось', dueDay: today);
      await repo.setDone(doneId, true);
      final tasks = await repo.watchTasks().first;

      final snapshot = buildWidgetSnapshot(
        now: DateTime.now(),
        tasks: tasks,
        habits: const [],
        logs: const [],
        english: true,
        localeTag: 'en',
      );

      expect(snapshot['percent'], 50);
      expect(snapshot['planDone'], 1);
      expect(snapshot['planTotal'], 2);
      expect(snapshot['week'], hasLength(7));
      expect((snapshot['week'] as List).last, 50);
      expect(snapshot['weekLabels'], hasLength(7));
      final widgetTasks = snapshot['tasks'] as List;
      expect(widgetTasks, hasLength(1));
      final entry = widgetTasks.single as Map<String, Object?>;
      expect(entry['id'], isNotEmpty);
      expect(entry['title'], 'Осталось');
      expect(entry['done'], isFalse);
    },
  );

  test('без запланированных дел процент равен -1', () async {
    final snapshot = buildWidgetSnapshot(
      now: DateTime.now(),
      tasks: const [],
      habits: const [],
      logs: const [],
      english: false,
      localeTag: 'ru',
    );

    expect(snapshot['percent'], -1);
    expect((snapshot['week'] as List).every((value) => value == -1), isTrue);
  });
}
