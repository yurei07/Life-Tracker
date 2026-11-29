import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';

const _habitColumnsV1 = '''
CREATE TABLE habits (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL,
  target REAL NOT NULL DEFAULT 1,
  unit TEXT NOT NULL DEFAULT '',
  schedule_kind TEXT NOT NULL,
  weekdays INTEGER NOT NULL DEFAULT 127,
  times_per_week INTEGER NOT NULL DEFAULT 3,
  color INTEGER NOT NULL,
  created_day TEXT NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
);
CREATE TABLE habit_logs (
  id TEXT NOT NULL PRIMARY KEY,
  habit_id TEXT NOT NULL,
  day TEXT NOT NULL,
  status TEXT NOT NULL,
  value REAL NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
);
''';

const _habitChangedAt = '''
ALTER TABLE habits ADD COLUMN changed_at INTEGER NOT NULL DEFAULT 0;
UPDATE habits SET changed_at = updated_at * 1000;
ALTER TABLE habit_logs ADD COLUMN changed_at INTEGER NOT NULL DEFAULT 0;
UPDATE habit_logs SET changed_at = updated_at * 1000;
''';

const _tasksV3 = '''
CREATE TABLE tasks (
  id TEXT NOT NULL PRIMARY KEY,
  title TEXT NOT NULL,
  due_day TEXT,
  done INTEGER NOT NULL DEFAULT 0,
  changed_at INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
);
CREATE TABLE notes (
  id TEXT NOT NULL PRIMARY KEY,
  title TEXT NOT NULL DEFAULT '',
  body TEXT NOT NULL DEFAULT '',
  photo_id TEXT,
  changed_at INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
);
''';

const _tasksV4 = '''
ALTER TABLE tasks ADD COLUMN due_time TEXT;
ALTER TABLE tasks ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium';
ALTER TABLE tasks ADD COLUMN tags TEXT NOT NULL DEFAULT '';
CREATE TABLE calendar_events (
  id TEXT NOT NULL PRIMARY KEY,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  date TEXT NOT NULL,
  time TEXT,
  color INTEGER NOT NULL DEFAULT 4285369331,
  changed_at INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
);
''';

Future<void> _checkMigrated(int version) async {
  final dir = Directory('/tmp/opencode/life_tracker_migrations')
    ..createSync(recursive: true);
  final file = File(
    '${dir.path}/schema_${version}_${DateTime.now().microsecondsSinceEpoch}.sqlite',
  );
  final executor = NativeDatabase(
    file,
    setup: (raw) {
      for (final statement in _habitColumnsV1.split(';')) {
        if (statement.trim().isNotEmpty) raw.execute(statement);
      }
      if (version >= 2) {
        for (final statement in _habitChangedAt.split(';')) {
          if (statement.trim().isNotEmpty) raw.execute(statement);
        }
      }
      if (version >= 3) {
        for (final statement in _tasksV3.split(';')) {
          if (statement.trim().isNotEmpty) raw.execute(statement);
        }
      }
      if (version >= 4) {
        for (final statement in _tasksV4.split(';')) {
          if (statement.trim().isNotEmpty) raw.execute(statement);
        }
      }
      raw.execute('PRAGMA user_version = $version');
    },
  );
  final database = AppDatabase(executor);
  addTearDown(() async {
    await database.close();
    if (file.existsSync()) file.deleteSync();
  });
  await database.customSelect('SELECT 1').get();
  final columns = await database
      .customSelect("PRAGMA table_info('habits')")
      .get();
  final names = columns.map((row) => row.read<String>('name')).toSet();
  expect(names, containsAll(['description', 'blocks_json', 'changed_at']));

  final taskColumns = await database
      .customSelect("PRAGMA table_info('tasks')")
      .get();
  expect(
    taskColumns.map((row) => row.read<String>('name')),
    containsAll(['notes', 'priority', 'color', 'pinned', 'repeat_every_days']),
  );

  final noteColumns = await database
      .customSelect("PRAGMA table_info('notes')")
      .get();
  expect(
    noteColumns.map((row) => row.read<String>('name')),
    containsAll(['blocks_json', 'tags', 'icon', 'pinned']),
  );

  final goalColumns = await database
      .customSelect("PRAGMA table_info('goals')")
      .get();
  expect(
    goalColumns.map((row) => row.read<String>('name')),
    contains('blocks_json'),
  );

  final eventColumns = await database
      .customSelect("PRAGMA table_info('calendar_events')")
      .get();
  expect(
    eventColumns.map((row) => row.read<String>('name')),
    contains('priority'),
  );

  final habit = await database
      .customSelect('SELECT COUNT(*) AS c FROM habits')
      .getSingle();
  expect(habit.read<int>('c'), 0);
}

void main() {
  test('миграция со схемы 1 проходит без повторных колонок', () async {
    await _checkMigrated(1);
  });

  test('миграция со схемы 2 проходит', () async {
    await _checkMigrated(2);
  });

  test('миграция со схемы 3 проходит', () async {
    await _checkMigrated(3);
  });

  test('миграция со схемы 4 проходит', () async {
    await _checkMigrated(4);
  });
}
