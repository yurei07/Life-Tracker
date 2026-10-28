import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/shared/document/document_block.dart';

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

  test('описание, блоки и пункты привычки синхронизируются', () async {
    final id = await repo.createHabit(
      HabitDraft(
        name: 'Учёба',
        kind: HabitKind.check,
        target: 1,
        unit: '',
        schedule: ScheduleKind.daily,
        weekdays: 0x7F,
        timesPerWeek: 3,
        color: 0xFF2E7D6B,
        description: 'Готовиться к экзамену',
        blocks: [
          DocumentBlock.create(DocumentBlockType.todo)
              .copyWith(text: 'Открыть конспект'),
        ],
      ),
    );
    await repo.saveSubtasks(id, const [
      HabitSubtaskDraft(title: 'Прочитать теорию', done: true),
      HabitSubtaskDraft(title: 'Решить задачи'),
    ]);

    final changes = await repo.changesSince(0);
    final habitPayload = changes
        .firstWhere((change) => change.table == 'habits')
        .data;
    expect(habitPayload['description'], 'Готовиться к экзамену');
    expect(habitPayload['blocksJson'], contains('Открыть конспект'));

    final restoredDb = AppDatabase(NativeDatabase.memory());
    addTearDown(restoredDb.close);
    final restored = HabitRepository(restoredDb);
    await restored.applyChanges(changes);
    final habit = (await restored.watchHabits().first).single;
    expect(habit.description, 'Готовиться к экзамену');
    final subtasks = await restored.subtasksForHabit(habit.id);
    expect(subtasks, hasLength(2));
    expect(subtasks.first.done, isTrue);

    await restored.deleteHabit(habit.id);
    expect(await restored.watchSubtasks().first, isEmpty);
  });

  test('старый payload привычки не стирает новые поля', () async {
    final id = await repo.createHabit(
      const HabitDraft(
        name: 'Старая совместимость',
        kind: HabitKind.check,
        target: 1,
        unit: '',
        schedule: ScheduleKind.daily,
        weekdays: 0x7F,
        timesPerWeek: 3,
        color: 0xFF2E7D6B,
        description: 'Не потерять',
      ),
    );
    await repo.applyChanges([
      SyncChange(
        table: 'habits',
        id: id,
        changedAt: 9999999999999,
        deleted: false,
        data: {
          'id': id,
          'name': 'Обновлено',
          'kind': 'check',
          'target': 1.0,
          'unit': '',
          'scheduleKind': 'daily',
          'weekdays': 127,
          'timesPerWeek': 3,
          'color': 0xFF2E7D6B,
          'createdDay': '2026-10-01',
        },
      ),
    ]);
    final habit = (await repo.watchHabits().first).single;
    expect(habit.name, 'Обновлено');
    expect(habit.description, 'Не потерять');
  });

  test('заморозка доступна один раз в неделю', () async {
    await repo.createHabit(_draft);
    final habit = (await repo.watchHabits().first).single;

    expect(await repo.setFrozen(habit, '2026-11-02', frozen: true), isTrue);
    expect(await repo.setFrozen(habit, '2026-11-03', frozen: true), isFalse);
  });
}
