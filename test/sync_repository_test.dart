import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';

const _draft = HabitDraft(
  name: 'Читать',
  kind: HabitKind.check,
  target: 1,
  unit: '',
  schedule: ScheduleKind.daily,
  weekdays: 0x7F,
  timesPerWeek: 3,
  color: 0xFF2E7D6B,
);

Map<String, dynamic> _habitJson(String id, String name) {
  return {
    'id': id,
    'name': name,
    'kind': 'check',
    'target': 1.0,
    'unit': '',
    'scheduleKind': 'daily',
    'weekdays': 127,
    'timesPerWeek': 3,
    'color': 0xFF2E7D6B,
    'createdDay': '2026-10-01',
  };
}

void main() {
  late AppDatabase db;
  late HabitRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = HabitRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('локальная привычка попадает в выгрузку', () async {
    await repo.createHabit(_draft);
    final changes = await repo.changesSince(0);
    final habits = changes.where((change) => change.table == 'habits');
    expect(habits, hasLength(1));
    expect(habits.single.deleted, isFalse);
  });

  test('устаревшее изменение с сервера не перезаписывает локальное', () async {
    await repo.createHabit(_draft);
    final habit = (await repo.watchHabits().first).single;
    await repo.applyChanges([
      SyncChange(
        table: 'habits',
        id: habit.id,
        changedAt: 1,
        deleted: false,
        data: _habitJson(habit.id, 'Старое'),
      ),
    ]);
    expect((await repo.watchHabits().first).single.name, 'Читать');
  });

  test('более новое изменение с сервера применяется', () async {
    await repo.createHabit(_draft);
    final habit = (await repo.watchHabits().first).single;
    await repo.applyChanges([
      SyncChange(
        table: 'habits',
        id: habit.id,
        changedAt: 9999999999999,
        deleted: false,
        data: _habitJson(habit.id, 'Новое'),
      ),
    ]);
    expect((await repo.watchHabits().first).single.name, 'Новое');
  });

  test('удаление с сервера прячет привычку', () async {
    await repo.createHabit(_draft);
    final habit = (await repo.watchHabits().first).single;
    await repo.applyChanges([
      SyncChange(
        table: 'habits',
        id: habit.id,
        changedAt: 10000000000000,
        deleted: true,
        data: _habitJson(habit.id, 'Читать'),
      ),
    ]);
    expect(await repo.watchHabits().first, isEmpty);
  });
}
