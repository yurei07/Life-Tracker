import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';

final _today = DateTime(2026, 10, 26);

Habit _habit({
  ScheduleKind schedule = ScheduleKind.daily,
  HabitKind kind = HabitKind.check,
  double target = 1,
  double? minTarget,
  double? maxTarget,
  String difficulty = 'norm',
  int weekdays = 0x7F,
  int timesPerWeek = 3,
  String createdDay = '2026-10-01',
}) {
  return Habit(
    id: 'h1',
    name: 'Test',
    kind: kind,
    target: target,
    minTarget: minTarget,
    maxTarget: maxTarget,
    difficulty: difficulty,
    unit: '',
    scheduleKind: schedule,
    weekdays: weekdays,
    timesPerWeek: timesPerWeek,
    color: 0xFF2E7D6B,
    createdDay: createdDay,
    description: '',
    folder: 'personal',
    changedAt: 0,
    updatedAt: DateTime(2026),
    deletedAt: null,
  );
}

HabitLog _log(
  String day, {
  LogStatus status = LogStatus.done,
  double value = 1,
}) {
  return HabitLog(
    id: logId('h1', day),
    habitId: 'h1',
    day: day,
    status: status,
    value: value,
    changedAt: 0,
    updatedAt: DateTime(2026),
    deletedAt: null,
  );
}

void main() {
  _testWeeklyDayCounting();
  group('расписание', () {
    test('дни недели: только понедельник и среда', () {
      final habit = _habit(schedule: ScheduleKind.weekdays, weekdays: 0x05);
      expect(isDueOn(habit, DateTime(2026, 10, 26)), isTrue);
      expect(isDueOn(habit, DateTime(2026, 10, 27)), isFalse);
      expect(isDueOn(habit, DateTime(2026, 10, 28)), isTrue);
    });
  });

  group('сложность Мин/Норм/Макс', () {
    test('действующая норма следует за выбранным уровнем', () {
      final norm = _habit(
        kind: HabitKind.count,
        target: 20,
        minTarget: 10,
        maxTarget: 30,
      );
      expect(effectiveTarget(norm), 20);
      expect(
        effectiveTarget(
          _habit(
            kind: HabitKind.count,
            target: 20,
            minTarget: 10,
            maxTarget: 30,
            difficulty: 'min',
          ),
        ),
        10,
      );
      expect(
        effectiveTarget(
          _habit(
            kind: HabitKind.count,
            target: 20,
            minTarget: 10,
            maxTarget: 30,
            difficulty: 'max',
          ),
        ),
        30,
      );
    });

    test('незаполненные пороги приравниваются к норме', () {
      final habit = _habit(kind: HabitKind.count, target: 20, difficulty: 'min');
      expect(effectiveTarget(habit), 20);
    });

    test('неизвестный уровень откатывается к норме', () {
      final habit = _habit(kind: HabitKind.count, target: 20, difficulty: 'xxx');
      expect(habitDifficultyOf(habit), HabitDifficulty.norm);
      expect(effectiveTarget(habit), 20);
    });

    test('isCompleted считает по действующей норме', () {
      final min = _habit(
        kind: HabitKind.count,
        target: 20,
        minTarget: 10,
        difficulty: 'min',
      );
      expect(isCompleted(min, _log('2026-10-26', value: 10)), isTrue);
      final norm = _habit(kind: HabitKind.count, target: 20, minTarget: 10);
      expect(isCompleted(norm, _log('2026-10-26', value: 10)), isFalse);
    });
  });

  group('серия по дням', () {
    test('считает подряд выполненные дни до сегодня', () {
      final habit = _habit(createdDay: '2026-10-20');
      final logs = [_log('2026-10-24'), _log('2026-10-25'), _log('2026-10-26')];
      final stats = computeStats(habit, logs, _today);
      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
    });

    test('сегодняшний невыполненный день серию не ломает', () {
      final habit = _habit(createdDay: '2026-10-20');
      final logs = [_log('2026-10-24'), _log('2026-10-25')];
      expect(computeStats(habit, logs, _today).currentStreak, 2);
    });

    test('заморозка серию не ломает', () {
      final habit = _habit(createdDay: '2026-10-20');
      final logs = [
        _log('2026-10-24'),
        _log('2026-10-25', status: LogStatus.frozen, value: 0),
        _log('2026-10-26'),
      ];
      expect(computeStats(habit, logs, _today).currentStreak, 2);
    });

    test('пропущенный день серию прерывает', () {
      final habit = _habit(createdDay: '2026-10-20');
      final logs = [_log('2026-10-24'), _log('2026-10-26')];
      expect(computeStats(habit, logs, _today).currentStreak, 1);
    });
  });

  group('количественные привычки', () {
    test('засчитываются, когда значение достигает цели', () {
      final habit = _habit(kind: HabitKind.count, target: 2);
      expect(isCompleted(habit, _log('2026-10-26', value: 1)), isFalse);
      expect(isCompleted(habit, _log('2026-10-26', value: 2)), isTrue);
    });
  });

  group('недельные привычки', () {
    test(
      'неделя засчитывается по числу выполнений, текущая серию не ломает',
      () {
        final habit = _habit(
          schedule: ScheduleKind.weekly,
          timesPerWeek: 2,
          createdDay: '2026-10-05',
        );
        final logs = [
          _log('2026-10-19'),
          _log('2026-10-21'),
          _log('2026-10-26'),
        ];
        final stats = computeStats(habit, logs, _today);
        expect(stats.currentStreak, 1);
        expect(stats.weekDone, 1);
      },
    );
  });

  group('заморозка', () {
    test('одна заморозка в неделю', () {
      final habit = _habit(createdDay: '2026-10-01');
      final logs = [_log('2026-10-27', status: LogStatus.frozen, value: 0)];
      expect(canFreeze(habit, logs, DateTime(2026, 10, 28)), isFalse);
      expect(canFreeze(habit, logs, DateTime(2026, 11, 2)), isTrue);
    });

    test('выполненный день заморозить нельзя', () {
      final habit = _habit(createdDay: '2026-10-01');
      expect(canFreeze(habit, [_log('2026-10-26')], _today), isFalse);
    });

    test('недельную привычку заморозить нельзя', () {
      final habit = _habit(
        schedule: ScheduleKind.weekly,
        createdDay: '2026-10-01',
      );
      expect(canFreeze(habit, const [], _today), isFalse);
    });

    test('с лимитом 2 вторая заморозка в неделе доступна', () {
      final habit = _habit(createdDay: '2026-10-01');
      final monday = _log('2026-10-26', status: LogStatus.frozen, value: 0);
      final tuesday = _log('2026-10-27', status: LogStatus.frozen, value: 0);

      // Понедельник заморожен: вторая заморозка в этой неделе —
      // по умолчанию нет, с лимитом 2 — да.
      expect(canFreeze(habit, [monday], DateTime(2026, 10, 28)), isFalse);
      expect(
        canFreeze(habit, [monday], DateTime(2026, 10, 28), limitPerWeek: 2),
        isTrue,
      );

      // Обе заморозки израсходованы — среда больше не замораживается.
      expect(
        canFreeze(
          habit,
          [monday, tuesday],
          DateTime(2026, 10, 28),
          limitPerWeek: 2,
        ),
        isFalse,
      );

      // В следующей неделе заморозка снова доступна.
      expect(
        canFreeze(habit, [monday, tuesday], DateTime(2026, 11, 4)),
        isTrue,
      );
    });

    test('лимит меньше единицы трактуются как один', () {
      final habit = _habit(createdDay: '2026-10-01');
      final logs = [_log('2026-10-26', status: LogStatus.frozen, value: 0)];
      expect(
        canFreeze(habit, logs, DateTime(2026, 10, 28), limitPerWeek: 0),
        isFalse,
      );
    });
  });
}

void _testWeeklyDayCounting() {
  test('countsTowardDay: недельная привычка не «должна» в день', () {
    final habit = _habit(schedule: ScheduleKind.weekly, timesPerWeek: 3);
    final monday = DateTime(2026, 11, 30);
    expect(isDueOn(habit, monday), isTrue);
    expect(countsTowardDay(habit, monday), isFalse);

    final daily = _habit(schedule: ScheduleKind.daily, timesPerWeek: 3);
    expect(countsTowardDay(daily, monday), isTrue);
  });

  test('недельная отметка не портит дневную сводку', () {
    final habit = _habit(schedule: ScheduleKind.weekly, timesPerWeek: 3);
    final monday = DateTime(2026, 11, 30);
    final log = HabitLog(
      id: logId(habit.id, '2026-11-30'),
      habitId: habit.id,
      day: '2026-11-30',
      status: LogStatus.done,
      value: 1,
      changedAt: 0,
      updatedAt: DateTime(2026, 11, 30),
    );
    final summary = buildDaySummary(
      day: monday,
      habits: [habit],
      logs: [log],
      tasks: const [],
      notes: const [],
      goals: const [],
    );
    expect(summary.habitsDue, 0, reason: 'недельная не считается «должной»');
    expect(summary.doneHabitNames, contains(habit.name),
        reason: 'отметка дня зачитывается позитивно');
  });
}
