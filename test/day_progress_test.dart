import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/today/domain/day_progress.dart';

Habit _habit(
  String id, {
  ScheduleKind kind = ScheduleKind.daily,
  int weekdays = 127,
}) {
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
    createdDay: '2026-12-01',
    description: '',
    folder: 'personal',
    changedAt: 0,
    updatedAt: DateTime(2026, 12, 1),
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

HabitLog _log(String habitId, String day, {LogStatus status = LogStatus.done}) {
  return HabitLog(
    id: '$habitId:$day',
    habitId: habitId,
    day: day,
    status: status,
    value: 1,
    changedAt: 0,
    updatedAt: DateTime(2026, 12, 1),
  );
}

void main() {
  final today = DateTime(2026, 12, 14); // понедельник
  final key = dayKey(today);

  test('задачи и привычки считаются наравне', () {
    final progress = computeDayProgress(
      tasks: [
        _task('t1', dueDay: key, done: true),
        _task('t2', dueDay: key),
        _task('t3'), // без даты — тоже «сегодня»
      ],
      habits: [_habit('h1'), _habit('h2')],
      logs: [_log('h1', key)],
      today: today,
      includeHabits: true,
    );
    expect(progress.tasksDone, 1);
    expect(progress.tasksTotal, 3);
    expect(progress.habitsDone, 1);
    expect(progress.habitsTotal, 2);
    expect(progress.done, 2);
    expect(progress.total, 5);
    expect(progress.percent, 40);
    expect(progress.breakdownIsConsistent, isTrue);
  });

  test('пустой день: нет NaN, percent = 0, плана нет', () {
    final progress = computeDayProgress(
      tasks: const [],
      habits: const [],
      logs: const [],
      today: today,
      includeHabits: true,
    );
    expect(progress.percent, 0);
    expect(progress.hasPlan, isFalse);
    expect(progress.allDone, isFalse);
  });

  test('выключенные привычки не влияют на процент', () {
    final progress = computeDayProgress(
      tasks: [
        _task('t1', dueDay: key, done: true),
        _task('t2', dueDay: key),
      ],
      habits: [_habit('h1'), _habit('h2')],
      logs: const [],
      today: today,
      includeHabits: false,
    );
    expect(progress.total, 2);
    expect(progress.percent, 50);
    // Расшифровка всё равно показывает привычки.
    expect(progress.habitsTotal, 2);
    expect(progress.habitsDone, 0);
  });

  test('учитываются только привычки, актуальные на сегодня', () {
    final progress = computeDayProgress(
      tasks: const [],
      habits: [
        _habit('daily'), // ежедневная — должна сегодня
        // N раз в неделю: входит в план дня, пока недельная норма не закрыта.
        _habit('weekly', kind: ScheduleKind.weekly),
        _habit(
          'wed',
          kind: ScheduleKind.weekdays,
          weekdays: 1 << 2,
        ), // среда, сегодня Пн — нет
        _habit(
          'deleted-day',
          kind: ScheduleKind.weekdays,
          weekdays: 1 << 0,
        ), // понедельник — должна
      ],
      logs: [_log('daily', key), _log('weekly', key)],
      today: today,
      includeHabits: true,
    );
    // Недельная привычка ещё не закрыта (1 из 3), wed не на сегодня.
    expect(progress.habitsTotal, 3);
    // daily выполнена, deleted-day нет; отметка weekly не делает её
    // «выполненной» в дневном плане.
    expect(progress.habitsDone, 1);
    expect(progress.percent, 33);
  });

  test('закрытая недельная привычка не входит в план дня', () {
    final wednesday = DateTime(2026, 12, 16);
    final wedKey = dayKey(wednesday);
    final progress = computeDayProgress(
      tasks: const [],
      habits: [_habit('weekly', kind: ScheduleKind.weekly)],
      logs: [
        _log('weekly', dayKey(addDays(wednesday, -2))),
        _log('weekly', dayKey(addDays(wednesday, -1))),
        _log('weekly', wedKey),
      ],
      today: wednesday,
      includeHabits: true,
    );
    // Недельная норма 3/3 закрыта — привычка уходит из дневного плана.
    expect(progress.habitsTotal, 0);
    expect(progress.habitsDone, 0);
    expect(progress.hasPlan, isFalse);
  });

  test('выполнено всё: allDone и 100%', () {
    final progress = computeDayProgress(
      tasks: [_task('t1', dueDay: key, done: true)],
      habits: [_habit('h1')],
      logs: [_log('h1', key)],
      today: today,
      includeHabits: true,
    );
    expect(progress.percent, 100);
    expect(progress.allDone, isTrue);
  });

  test('задачи других дней и удалённые не считаются', () {
    final other = dayKey(addDays(today, -1));
    final progress = computeDayProgress(
      tasks: [
        _task('other', dueDay: other, done: true),
        _task('deleted', dueDay: key),
      ],
      habits: const [],
      logs: const [],
      today: today,
      includeHabits: true,
    );
    expect(progress.tasksTotal, 1);
    expect(progress.tasksDone, 0);
  });

  test('счётная привычка выполнена при достижении цели', () {
    final counter = _habit('counter')
        .copyWith(kind: HabitKind.count, target: 5);
    final progress = computeDayProgress(
      tasks: const [],
      habits: [counter],
      logs: [
        HabitLog(
          id: 'counter:$key',
          habitId: 'counter',
          day: key,
          status: LogStatus.done,
          value: 5,
          changedAt: 0,
          updatedAt: DateTime(2026, 12, 1),
        ),
      ],
      today: today,
      includeHabits: true,
    );
    expect(progress.habitsDone, 1);
    expect(progress.percent, 100);
  });
}

extension on DayProgress {
  /// Сверка: done/total согласованы с настройкой includeHabits.
  bool get breakdownIsConsistent =>
      done == tasksDone + (includeHabits ? habitsDone : 0);
}
