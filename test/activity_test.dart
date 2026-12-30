import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/today/domain/activity.dart';

Habit _habit(
  String id, {
  ScheduleKind kind = ScheduleKind.daily,
  int weekdays = 127,
  HabitKind habitKind = HabitKind.check,
  double target = 1,
  double? minTarget,
  double? maxTarget,
  String difficulty = 'norm',
  String createdDay = '2026-12-01',
}) {
  return Habit(
    id: id,
    name: id,
    kind: habitKind,
    target: target,
    minTarget: minTarget,
    maxTarget: maxTarget,
    difficulty: difficulty,
    unit: '',
    scheduleKind: kind,
    weekdays: weekdays,
    timesPerWeek: 3,
    color: 0xFF000000,
    createdDay: createdDay,
    description: '',
    folder: 'personal',
    changedAt: 0,
    updatedAt: DateTime(2026, 12, 1),
  );
}

HabitLog _log(
  String habitId,
  String day, {
  LogStatus status = LogStatus.done,
  double value = 1,
}) {
  return HabitLog(
    id: '$habitId:$day',
    habitId: habitId,
    day: day,
    status: status,
    value: value,
    changedAt: 0,
    updatedAt: DateTime(2026, 12, 1),
  );
}

Task _task(String id, {bool done = true, DateTime? completedAt}) {
  return Task(
    id: id,
    title: id,
    notes: '',
    priority: 'medium',
    tags: '',
    color: 0xFF6D9BFF,
    pinned: false,
    done: done,
    completedAt: completedAt,
    reminderMinutes: -2,
    reminderRepeat: 'once',
    changedAt: 0,
    updatedAt: completedAt ?? DateTime(2026, 12, 14),
  );
}

DayActivity _activity(
  List<Habit> habits,
  List<HabitLog> logs, {
  DateTime? day,
  int tasksDone = 0,
}) {
  final date = day ?? DateTime(2026, 12, 14);
  return computeDayActivity(
    day: date,
    habits: habits,
    logs: [
      for (final log in logs)
        if (log.day == dayKey(date)) log,
    ],
    tasksDone: tasksDone,
  );
}

void main() {
  test('частичный прогресс счётчика считается по действующей норме', () {
    final habit = _habit(
      'h1',
      habitKind: HabitKind.count,
      target: 20,
      minTarget: 10,
      difficulty: 'min',
    );
    final activity = computeDayActivity(
      day: DateTime(2026, 12, 10),
      habits: [habit],
      logs: [_log('h1', '2026-12-10', value: 10)],
      tasksDone: 0,
    );
    expect(activity.habitsDone, 1);
    expect(activity.habitProgress, 1);
    expect(activity.habitLevel, 4);
  });
  final today = DateTime(2026, 12, 16); // среда
  final key = dayKey(DateTime(2026, 12, 14));

  test('сетка: 12 недель с понедельника, заканчивается текущей неделей', () {
    final first = activityGridStart(today);
    expect(first, DateTime(2026, 9, 28));
    expect(first.weekday, DateTime.monday);
    expect(addDays(first, activityWeeks * 7 - 1), DateTime(2026, 12, 20));
  });

  test('выполненная недельная привычка красит день без других привычек', () {
    final activity = _activity(
      [_habit('weekly', kind: ScheduleKind.weekly)],
      [_log('weekly', key)],
    );
    expect(activity.habitsDue, 1);
    expect(activity.habitsDone, 1);
    expect(activity.level, 4);
  });

  test('невыполненная недельная привычка не считается пропуском', () {
    final activity = _activity([
      _habit('weekly', kind: ScheduleKind.weekly),
    ], const []);
    expect(activity.habitsDue, 0);
    expect(activity.habitsDone, 0);
    expect(activity.level, 0);
  });

  test(
    'сделанное не превосходит долженное: дневная пропущена, недельная выполнена',
    () {
      final activity = _activity(
        [_habit('daily'), _habit('weekly', kind: ScheduleKind.weekly)],
        [_log('weekly', key)],
      );
      expect(activity.habitsDue, 2);
      expect(activity.habitsDone, 1);
      expect(activity.level, 2);
    },
  );

  test('замороженный день считается выполненным', () {
    final activity = _activity(
      [_habit('a'), _habit('b')],
      [_log('a', key), _log('b', key, status: LogStatus.frozen)],
    );
    expect(activity.habitsDone, 2);
    expect(activity.habitsDue, 2);
    expect(activity.level, 4);
  });

  test('счётная привычка учитывается пропорционально', () {
    final activity = _activity(
      [
        _habit('count', habitKind: HabitKind.count, target: 10),
        _habit('check'),
      ],
      [_log('count', key, value: 5), _log('check', key)],
    );
    expect(activity.habitProgress, 1.5);
    expect(activity.habitsDone, 1);
    expect(activity.level, 3);
  });

  test('привычки не в свой день и созданные позже не считаются', () {
    final activity = _activity(
      [
        _habit('wed', kind: ScheduleKind.weekdays, weekdays: 1 << 2), // среда
        _habit('new', createdDay: '2026-12-15'), // создана 15-го
        _habit('daily'),
      ],
      [_log('daily', key)],
    );
    expect(activity.habitsDue, 1);
    expect(activity.habitsDone, 1);
    expect(activity.level, 4);
  });

  test('уровни привычек: четверти плана', () {
    for (final (done, level) in [(1, 1), (2, 2), (3, 3), (4, 4)]) {
      final activity = _activity(
        [for (var i = 0; i < 4; i++) _habit('h$i')],
        [for (var i = 0; i < done; i++) _log('h$i', key)],
      );
      expect(activity.level, level, reason: '$done из 4');
    }
    expect(_activity([_habit('h')], const []).level, 0);
  });

  test('уровень задач: 1–4 и больше, берётся больший из двух', () {
    expect(_activity(const [], const [], tasksDone: 0).level, 0);
    expect(_activity(const [], const [], tasksDone: 1).level, 1);
    expect(_activity(const [], const [], tasksDone: 3).level, 3);
    expect(_activity(const [], const [], tasksDone: 9).level, 4);
    expect(_activity([_habit('h')], const [], tasksDone: 2).level, 2);
  });

  test('задачи распределяются по дню выполнения', () {
    final tasks = [
      _task('mon', completedAt: DateTime(2026, 12, 14, 19)),
      _task('tue', completedAt: DateTime(2026, 12, 15, 12)),
      _task('not-done', done: false),
    ];
    expect(completedTasksByDay(tasks), {'2026-12-14': 1, '2026-12-15': 1});
    expect(
      tasksCompletedOn(tasks, DateTime(2026, 12, 14)).map((task) => task.id),
      ['mon'],
    );
  });

  test('ночная задача относится к предыдущему дню при сдвиге конца дня', () {
    final tasks = [_task('night', completedAt: DateTime(2026, 12, 15, 1, 30))];
    expect(completedTasksByDay(tasks), {'2026-12-15': 1});
    expect(completedTasksByDay(tasks, shiftMinutes: 4 * 60), {'2026-12-14': 1});
    expect(tasksCompletedOn(tasks, DateTime(2026, 12, 14)), isEmpty);
    expect(
      tasksCompletedOn(tasks, DateTime(2026, 12, 14), shiftMinutes: 4 * 60),
      hasLength(1),
    );
  });

  test('задача без даты завершения берёт день последнего изменения', () {
    final tasks = [_task('legacy')];
    expect(completedTasksByDay(tasks), {'2026-12-14': 1});
  });
}
