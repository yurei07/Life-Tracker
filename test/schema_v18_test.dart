import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/data/xp_repository.dart';

void main() {
  late Directory dir;
  late File file;
  late AppDatabase db;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lt_v18');
    file = File('${dir.path}/v18.db');
    db = AppDatabase(NativeDatabase(file));
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  /// Даунгрейд до v17: убираем колонки и таблицу, добавленные в v18.
  Future<void> downgradeTo17(AppDatabase database) async {
    await database.customStatement(
      'ALTER TABLE tasks DROP COLUMN reminders_json',
    );
    await database.customStatement(
      'ALTER TABLE calendar_events DROP COLUMN reminders_json',
    );
    await database.customStatement(
      'ALTER TABLE notes DROP COLUMN linked_goal_id',
    );
    await database.customStatement(
      'ALTER TABLE notes DROP COLUMN linked_task_id',
    );
    await database.customStatement('DROP TABLE xp_events');
    await database.customStatement('PRAGMA user_version = 17');
  }

  test('миграция v17 -> v18: колонки, таблица XP и старые данные', () async {
    final tasks = db.tasks;
    await db
        .into(tasks)
        .insert(
          TasksCompanion.insert(
            id: 't1',
            title: 'Задача до миграции',
            updatedAt: DateTime(2026, 12, 1),
          ),
        );
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            id: 'n1',
            title: Value('Заметка'),
            createdAt: DateTime(2026, 12, 1),
            updatedAt: DateTime(2026, 12, 1),
          ),
        );

    await downgradeTo17(db);
    await db.close();

    // Открываем снова: миграция v17 -> v18 накатывает колонки и таблицу.
    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);

    final taskColumns = await reopened
        .customSelect('PRAGMA table_info(tasks)')
        .get();
    expect(
      taskColumns.map((row) => row.read<String>('name')),
      contains('reminders_json'),
    );

    final noteColumns = await reopened
        .customSelect('PRAGMA table_info(notes)')
        .get();
    final noteNames = noteColumns.map((row) => row.read<String>('name')).toSet();
    expect(noteNames, containsAll(['linked_goal_id', 'linked_task_id']));

    final eventColumns = await reopened
        .customSelect('PRAGMA table_info(calendar_events)')
        .get();
    expect(
      eventColumns.map((row) => row.read<String>('name')),
      contains('reminders_json'),
    );

    // Таблица XP живёт локально и сразу работает.
    final xp = XpRepository(reopened);
    await xp.add(day: '2026-12-16', kind: 'task', delta: 10, targetId: 't1');
    expect((await xp.all()).single.delta, 10);

    // Старые записи не тронуты, новые поля пустые.
    final task = await (reopened.select(reopened.tasks)
          ..where((row) => row.id.equals('t1')))
        .getSingle();
    expect(task.title, 'Задача до миграции');
    expect(task.remindersJson, isNull);

    final note = await (reopened.select(reopened.notes)
          ..where((row) => row.id.equals('n1')))
        .getSingle();
    expect(note.linkedGoalId, isNull);
    expect(note.linkedTaskId, isNull);
  });
}
