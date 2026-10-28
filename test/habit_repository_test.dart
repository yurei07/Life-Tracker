import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';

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

  test('привычка создаётся, отмечается, снимается и удаляется', () async {
    await repo.createHabit(_draft);
    final habit = (await repo.watchHabits().first).single;
    expect(habit.name, 'Читать');

    await repo.setValue(habit.id, '2026-10-26', 1);
    expect(await repo.logsForHabit(habit.id), hasLength(1));

    await repo.setValue(habit.id, '2026-10-26', 0);
    expect(await repo.logsForHabit(habit.id), isEmpty);

    await repo.deleteHabit(habit.id);
    expect(await repo.watchHabits().first, isEmpty);
  });

  test('заморозка доступна один раз в неделю', () async {
    await repo.createHabit(_draft);
    final habit = (await repo.watchHabits().first).single;

    expect(await repo.setFrozen(habit, '2026-11-02', frozen: true), isTrue);
    expect(await repo.setFrozen(habit, '2026-11-03', frozen: true), isFalse);
  });
}
