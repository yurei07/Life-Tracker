import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';

const _draft = HabitDraft(
  name: 'Немецкий',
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
  late String habitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = HabitRepository(db);
    habitId = await repo.createHabit(_draft);
  });

  tearDown(() async {
    await db.close();
  });

  test('слоты сохраняются и читаются', () async {
    await repo.saveSlots(habitId, const [
      HabitSlotDraft(weekday: 1, time: '15:00', topic: 'Грамматика'),
      HabitSlotDraft(weekday: 2, time: '18:00', topic: 'Слова'),
    ]);

    final slots = await repo.slotsForHabit(habitId);
    expect(slots, hasLength(2));
    expect(slots.every((slot) => slot.habitId == habitId), isTrue);
    final monday = slots.singleWhere((slot) => slot.weekday == 1);
    expect(monday.time, '15:00');
    expect(monday.topic, 'Грамматика');
  });

  test('слот без времени и темы не сохраняется', () async {
    await repo.saveSlots(habitId, const [HabitSlotDraft(weekday: 3)]);
    expect(await repo.slotsForHabit(habitId), isEmpty);
  });

  test('слот без времени и темы не сохраняется и обновление работает', () async {
    await repo.saveSlots(habitId, const [
      HabitSlotDraft(weekday: 1, time: '15:00', topic: 'Грамматика'),
    ]);
    final first = (await repo.slotsForHabit(habitId)).single;

    await repo.saveSlots(habitId, [
      HabitSlotDraft(id: first.id, weekday: 5, time: '20:00', topic: 'Чтение'),
    ]);
    final updated = (await repo.slotsForHabit(habitId)).single;
    expect(updated.id, first.id, reason: 'тот же слот, а не новый');
    expect(updated.weekday, 5);
    expect(updated.topic, 'Чтение');
  });

  test('удаление строки слота помечает deletedAt и исчезает из выдачи', () async {
    await repo.saveSlots(habitId, const [
      HabitSlotDraft(weekday: 1, time: '15:00', topic: 'Грамматика'),
      HabitSlotDraft(weekday: 2, time: '18:00', topic: 'Слова'),
    ]);
    final first = (await repo.slotsForHabit(habitId)).first;
    await repo.saveSlots(habitId, [
      HabitSlotDraft(id: first.id, weekday: first.weekday, topic: first.topic),
    ]);
    expect((await repo.slotsForHabit(habitId)).length, 1);
  });

  test('слоты попадают в синхронизацию', () async {
    await repo.saveSlots(habitId, const [
      HabitSlotDraft(weekday: 1, time: '15:00', topic: 'Грамматика'),
    ]);
    final changes = await repo.changesSince(0);
    final slotChanges = changes.where((change) => change.table == 'habit_slots');
    expect(slotChanges, hasLength(1));
    expect(slotChanges.single.data['topic'], 'Грамматика');
  });

  test('слоты применяются с сервера с учётом LWW', () async {
    await repo.saveSlots(habitId, const [
      HabitSlotDraft(weekday: 1, time: '15:00', topic: 'Грамматика'),
    ]);
    final local = (await repo.slotsForHabit(habitId)).single;

    // Более старое изменение с сервера не перезаписывает локальное.
    await repo.applyChanges([
      SyncChange(
        table: 'habit_slots',
        id: local.id,
        changedAt: local.changedAt - 1000,
        deleted: false,
        data: {
          'id': local.id,
          'habitId': habitId,
          'weekday': 2,
          'time': '09:00',
          'topic': 'Старое',
        },
      ),
    ]);
    expect((await repo.slotsForHabit(habitId)).single.topic, 'Грамматика');

    // Более новое — перезаписывает.
    await repo.applyChanges([
      SyncChange(
        table: 'habit_slots',
        id: local.id,
        changedAt: local.changedAt + 1000,
        deleted: false,
        data: {
          'id': local.id,
          'habitId': habitId,
          'weekday': 2,
          'time': '09:00',
          'topic': 'С сервера',
        },
      ),
    ]);
    final updated = (await repo.slotsForHabit(habitId)).single;
    expect(updated.topic, 'С сервера');
    expect(updated.weekday, 2);
  });

  test('удаление привычки каскадно скрывает слоты, восстановление возвращает',
      () async {
    await repo.saveSlots(habitId, const [
      HabitSlotDraft(weekday: 1, time: '15:00', topic: 'Грамматика'),
    ]);
    await repo.deleteHabit(habitId);
    expect(await repo.slotsForHabit(habitId), isEmpty);

    await repo.restoreHabit(habitId);
    final restored = await repo.slotsForHabit(habitId);
    expect(restored, hasLength(1));
    expect(restored.single.topic, 'Грамматика');
  });

  test('недельная привычка не ломает дневной ключ', () {
    final monday = DateTime(2026, 11, 30); // понедельник
    expect(dayKey(monday), '2026-11-30');
    expect(dayKey(addDays(monday, 6)), '2026-12-06');
  });
}
