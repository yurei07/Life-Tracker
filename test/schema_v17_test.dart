import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/settings/data/data_wipe.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';

void main() {
  late Directory dir;
  late File file;
  late AppDatabase db;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lt_v17');
    file = File('${dir.path}/v17.db');
    db = AppDatabase(NativeDatabase(file));
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  /// Даунгрейд до v16: удаляем колонки, добавленные в v17,
  /// и откатываем PRAGMA user_version.
  Future<void> downgradeTo16(AppDatabase database) async {
    await database.customStatement(
      "ALTER TABLE tasks DROP COLUMN reminder_repeat",
    );
    await database.customStatement("ALTER TABLE tasks DROP COLUMN goal_id");
    await database.customStatement(
      "ALTER TABLE calendar_events DROP COLUMN reminder_repeat",
    );
    await database.customStatement('PRAGMA user_version = 16');
  }

  test('миграция v16 -> v17: колонки появляются, данные сохраняются', () async {
    // Создаём свежую v17-базу и запись, как это сделал бы старый клиент v16
    // (без новых полей).
    final tasks = TaskRepository(db);
    final taskId = await tasks.addTask('Задача до миграции', dueDay: '2026-12-14');
    final raw = await tasks.changesSince(0);
    expect(raw, isNotEmpty);

    await downgradeTo16(db);
    await db.close();

    // Открываем снова: миграция v16 -> v17 накатывает колонки.
    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);

    final columns = await reopened.customSelect('PRAGMA table_info(tasks)').get();
    final names = columns.map((row) => row.read<String>('name')).toSet();
    expect(names, containsAll(['reminder_repeat', 'goal_id']));

    final eventColumns = await reopened
        .customSelect('PRAGMA table_info(calendar_events)')
        .get();
    final eventNames = eventColumns.map((row) => row.read<String>('name')).toSet();
    expect(eventNames, contains('reminder_repeat'));

    // Старые записи читаются, значения по умолчанию на месте.
    final task = await (reopened.select(reopened.tasks)
          ..where((row) => row.id.equals(taskId)))
        .getSingle();
    expect(task.title, 'Задача до миграции');
    expect(task.reminderRepeat, 'once');
    expect(task.goalId, isNull);

    // Новые поля пишутся и читаются.
    await (reopened.update(reopened.tasks)
          ..where((row) => row.id.equals(taskId)))
        .write(
      TasksCompanion(
        reminderRepeat: const Value('daily'),
        goalId: const Value('goal-1'),
      ),
    );
    final updated = await (reopened.select(reopened.tasks)
          ..where((row) => row.id.equals(taskId)))
        .getSingle();
    expect(updated.reminderRepeat, 'daily');
    expect(updated.goalId, 'goal-1');
  });

  test('синхронизация: повтор напоминания и цель задачи переносятся между БД',
      () async {
    final first = TaskRepository(db);
    final id = await first.addTask(
      'Созвон',
      dueDay: '2026-12-14',
      dueTime: '18:00',
      reminderMinutes: 30,
      reminderRepeat: 'weekdays',
      goalId: 'goal-9',
    );
    final changes = await first.changesSince(0);
    expect(changes.single.data['reminderRepeat'], 'weekdays');
    expect(changes.single.data['goalId'], 'goal-9');

    // Вторая база применяется тем же кодом, что и сетевой клиент.
    final second = AppDatabase(NativeDatabase.memory());
    addTearDown(second.close);
    await TaskRepository(second).applyChanges(changes);
    final applied = await (second.select(second.tasks)
          ..where((row) => row.id.equals(id)))
        .getSingle();
    expect(applied.reminderMinutes, 30);
    expect(applied.reminderRepeat, 'weekdays');
    expect(applied.goalId, 'goal-9');
  });

  test('сброс данных: записи помечаются удалёнными и уходят в синхронизацию',
      () async {
    final tasks = TaskRepository(db);
    await tasks.addTask('Первая');
    await tasks.addTask('Вторая');
    final before = await tasks.changesSince(0);
    expect(before, hasLength(2));
    expect(before.every((change) => !change.deleted), isTrue);

    final removed = await wipeAllData(db);
    expect(removed, greaterThanOrEqualTo(2));

    final watch = await (db.select(db.tasks)
          ..where((row) => row.deletedAt.isNull()))
        .get();
    expect(watch, isEmpty);

    // changesSince отдаёт надгробия — синхронизация удалит записи и там.
    final after = await tasks.changesSince(0);
    expect(after, hasLength(2));
    expect(after.every((change) => change.deleted), isTrue);
  });
}
