import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/gamification/data/xp_repository.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/goals/data/goal_repository.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Habit _habit(String id, {ScheduleKind kind = ScheduleKind.daily, int weekdays = 127, String createdDay = '2026-11-01'}) {
  return Habit(
    id: id,
    name: id,
    kind: HabitKind.check,
    target: 1,
    unit: '',
    difficulty: 'norm',
    scheduleKind: kind,
    weekdays: weekdays,
    timesPerWeek: 3,
    color: 0xFF000000,
    createdDay: createdDay,
    description: '',
    folder: 'personal',
    changedAt: 0,
    updatedAt: DateTime(2026, 11, 1),
  );
}

Task _task(String id, {String? dueDay, bool done = false}) {
  return Task(
    id: id,
    title: id,
    notes: '',
    priority: 'medium',
    tags: '',
    color: 0xFF6D9BFF,
    pinned: false,
    reminderMinutes: -2,
    reminderRepeat: 'once',
    changedAt: 0,
    dueDay: dueDay,
    done: done,
    updatedAt: DateTime(2026, 12, 1),
  );
}

HabitLog _log(String habitId, String day) {
  return HabitLog(
    id: '$habitId:$day',
    habitId: habitId,
    day: day,
    status: LogStatus.done,
    value: 1,
    changedAt: 0,
    updatedAt: DateTime(2026, 11, 1),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late XpService service;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    service = XpService(db, await SharedPreferences.getInstance());
  });

  tearDown(() async {
    await db.close();
  });

  test('XP за действия и возврат при отмене', () async {
    await service.record('task', 't1');
    await service.record('subtask', 's1');
    await service.record('milestone', 'm1');
    await service.record('goal', 'g1');
    await service.record('task', 't1', undo: true);

    final events = await XpRepository(db).all();
    final byKind = {for (final event in events) event.kind: event.delta};
    expect(byKind['task'], xpTask);
    expect(byKind['subtask'], xpSubtask);
    expect(byKind['milestone'], xpMilestone);
    expect(byKind['goal'], xpGoal);
    expect(byKind['task_undo'], -xpTask);
  });

  test('бонус ×2 срабатывает после паузы от трёх дней', () async {
    final today = DateTime.now();
    await XpRepository(db).add(
      day: dayKey(addDays(today, -5)),
      kind: 'task',
      delta: xpTask,
    );
    await service.record('task', 't2');
    final events = await XpRepository(db).all();
    final last = events.first;
    expect(last.delta, xpTask * xpReturnMultiplier);
    expect(last.note, '×$xpReturnMultiplier');
  });

  test('первое поселение не штрафует историю', () async {
    final today = DateTime(2026, 12, 16);
    await service.settle(
      today: today,
      habits: [_habit('h')],
      // Привычка не выполнялась месяц — но штрафа не будет.
      logs: const [],
      tasks: const [],
    );
    expect(await XpRepository(db).all(), isEmpty);
  });

  test('поселение: пропуск привычки и просрочка дают штраф', () async {
    final today = DateTime(2026, 12, 16);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('xp.epochDay', '2026-11-20');
    await prefs.setString('xp.lastSettleDay', '2026-12-14');

    await service.settle(
      today: today,
      habits: [_habit('h')],
      logs: [_log('h', '2026-12-14')],
      tasks: [_task('t1', dueDay: '2026-12-15')],
    );

    final events = await XpRepository(db).all();
    // Поселяется только день 15 (14-й закрыт указателем lastSettle).
    expect(events, hasLength(1));
    final day15 = events.where((event) => event.day == '2026-12-15').single;
    expect(day15.kind, 'penalty');
    expect(day15.delta, -(xpPenaltyPerHabit + xpPenaltyPerTask));
    // 14-й день уже был «поселён» ранее — не обрабатывается повторно.
    expect(
      events.where((event) => event.day == '2026-12-14'),
      isEmpty,
    );
  });

  test('щит дисциплины спасает от штрафа', () async {
    final today = DateTime(2026, 12, 16);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('xp.epochDay', '2026-11-20');
    await prefs.setString('xp.lastSettleDay', '2026-12-14');

    final logs = [
      // 7 дней ритма до штрафного дня.
      for (var i = 2; i <= 8; i++)
        _log('h', dayKey(DateTime(2026, 12, 16 - i))),
    ];
    await service.settle(
      today: today,
      habits: [_habit('h')],
      logs: logs,
      tasks: const [],
    );

    final events = await XpRepository(db).all();
    expect(events.single.kind, 'shield');
    expect(events.single.delta, 0);
    expect(
      events.where((event) => event.kind == 'penalty'),
      isEmpty,
    );
  });

  test('неделя разгрузки и день отдыха штрафов не дают', () async {
    final today = DateTime(2026, 12, 16);
    final prefs = await SharedPreferences.getInstance();

    // День 15 декабря — 29-й день цикла: 5-я неделя, разгрузка.
    await prefs.setString('xp.epochDay', '2026-11-17');
    await prefs.setString('xp.lastSettleDay', '2026-12-14');
    await service.settle(
      today: today,
      habits: [_habit('h')],
      logs: const [],
      tasks: const [],
    );
    expect(await XpRepository(db).all(), isEmpty);

    // Явный день отдыха в обычной неделе тоже спасает.
    await prefs.setString('xp.epochDay', '2026-11-20');
    await prefs.setString('xp.lastSettleDay', '2026-12-14');
    await XpRepository(db).add(
      day: '2026-12-15',
      kind: 'rest',
      delta: 0,
    );
    await service.settle(
      today: today,
      habits: [_habit('h')],
      logs: const [],
      tasks: const [],
    );
    expect(
      (await XpRepository(db).all())
          .where((event) => event.kind == 'penalty'),
      isEmpty,
    );
  });

  test('день отдыха ставится и снимается кнопкой', () async {
    await service.markRestDay();
    expect(
      await XpRepository(db).hasDayKind(
        dayKey(DateTime.now()),
        'rest',
      ),
      isTrue,
    );
    // Повторная отметка не дублирует запись.
    await service.markRestDay();
    expect((await XpRepository(db).byKind('rest')), hasLength(1));

    await service.unmarkRestDay();
    expect(await XpRepository(db).byKind('rest'), isEmpty);
  });

  test('load: XP не уходит ниже нуля, состояние собрано', () async {
    final today = DateTime(2026, 12, 16);
    final repo = XpRepository(db);
    await repo.add(day: '2026-12-14', kind: 'task', delta: xpTask);
    await repo.add(day: '2026-12-15', kind: 'penalty', delta: -1000);

    final state = await service.load(
      today: today,
      habits: [_habit('h')],
      logs: [_log('h', '2026-12-15'), _log('h', '2026-12-16')],
      tasks: const [],
    );
    expect(state.xp, 0);
    expect(state.level, 1);
    expect(state.rhythm, 2);
    expect(state.shields, 0);
    expect(state.season.week, 1);
    expect(state.achievements.first.id, 'firstTask');
    expect(
      state.achievements.firstWhere((a) => a.id == 'level5').unlocked,
      isFalse,
    );
  });

  test('репозитории начисляют XP через хуки', () async {
    final hooks = XpHooks(service);
    final tasks = TaskRepository(db, hooks: hooks);
    final habits = HabitRepository(db, hooks: hooks);
    final goals = GoalRepository(db, hooks: hooks);

    final taskId = await tasks.addTask('Задача', dueDay: '2026-12-16');
    await tasks.setDone(taskId, true);
    await tasks.setDone(taskId, false);

    final habitId = await habits.createHabit(
      HabitDraft(
        name: 'Читать',
        kind: HabitKind.check,
        target: 1,
        unit: '',
        schedule: ScheduleKind.daily,
        weekdays: 127,
        timesPerWeek: 3,
        color: 0xFF2E7D6B,
      ),
    );
    await habits.setValue(habitId, dayKey(DateTime.now()), 1);

    await goals.addGoal(title: 'Цель', target: 10, unit: 'шт');
    final goal = (await goals.watchGoals().first).single;
    await goals.setCompleted(goal.id, true);
    await goals.setCompleted(goal.id, false);

    final kinds = (await XpRepository(db).all()).map((e) => e.kind).toSet();
    expect(kinds, containsAll(['task', 'task_undo', 'habit', 'goal']));
    expect(kinds.contains('goal_undo'), isTrue);
  });
}
