import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';

void main() {
  late Directory dir;
  late File file;
  late AppDatabase db;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lt_v19');
    file = File('${dir.path}/v19.db');
    db = AppDatabase(NativeDatabase(file));
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  /// Даунгрейд до v18: убираем колонки сложности, добавленные в v19.
  Future<void> downgradeTo18(AppDatabase database) async {
    await database.customStatement(
      'ALTER TABLE habits DROP COLUMN min_target',
    );
    await database.customStatement(
      'ALTER TABLE habits DROP COLUMN max_target',
    );
    await database.customStatement(
      'ALTER TABLE habits DROP COLUMN difficulty',
    );
    await database.customStatement('PRAGMA user_version = 18');
  }

  test('миграция v18 -> v19: пороги сложности и старые данные', () async {
    await db
        .into(db.habits)
        .insert(
          HabitsCompanion.insert(
            id: 'h1',
            name: 'Вода',
            kind: HabitKind.count,
            target: const Value(2.5),
            unit: const Value('л'),
            scheduleKind: ScheduleKind.daily,
            color: 0xFF2E7D6B,
            createdDay: '2026-12-01',
            updatedAt: DateTime(2026, 12, 1),
          ),
        );

    await downgradeTo18(db);
    await db.close();

    // Открываем снова: миграция v18 -> v19 накатывает колонки.
    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);

    final columns = await reopened
        .customSelect('PRAGMA table_info(habits)')
        .get();
    final names = columns.map((row) => row.read<String>('name')).toSet();
    expect(names, containsAll(['min_target', 'max_target', 'difficulty']));

    // Старая привычка не тронута: пороги пустые, уровень — обычный.
    final habit = await (reopened.select(reopened.habits)
          ..where((row) => row.id.equals('h1')))
        .getSingle();
    expect(habit.name, 'Вода');
    expect(habit.target, 2.5);
    expect(habit.minTarget, isNull);
    expect(habit.maxTarget, isNull);
    expect(habit.difficulty, 'norm');
  });
}
