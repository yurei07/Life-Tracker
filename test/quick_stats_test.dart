import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/today/domain/quick_stats.dart';

Habit _habit(String id) {
  return Habit(
    id: id,
    name: id,
    kind: HabitKind.check,
    target: 1,
    unit: '',
    scheduleKind: ScheduleKind.daily,
    weekdays: 127,
    timesPerWeek: 3,
    color: 0xFF000000,
    createdDay: '2026-11-01',
    description: '',
    folder: 'personal',
    changedAt: 0,
    updatedAt: DateTime(2026, 11, 1),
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
    completedAt: done ? DateTime(2026, 12, 16, 10) : null,
    updatedAt: DateTime(2026, 12, 1),
  );
}

Goal _goal(String id, {double progress = 0, double target = 100}) {
  return Goal(
    id: id,
    title: id,
    description: '',
    icon: 'flag',
    color: 0xFF7C9BFF,
    progress: progress,
    target: target,
    unit: '%',
    category: 'year',
    changedAt: 0,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );
}

void main() {
  final today = DateTime(2026, 12, 16); // среда

  test('пустые данные: уровеня 1, данных нет', () {
    final stats = computeQuickStats(
      today: today,
      habits: const [],
      logs: const [],
      tasks: const [],
      goals: const [],
    );
    expect(stats.hasData, isFalse);
    expect(stats.weekPercent, isNull);
    expect(stats.bestStreak, 0);
    expect(stats.goalsPercent, isNull);
    expect(stats.activeDays28, 0);
    expect(stats.level, 1);
    expect(stats.levelProgress, 0);
  });

  test('неделя, серия, цели и активные дни считаются вместе', () {
    final stats = computeQuickStats(
      today: today,
      habits: [_habit('Читать')],
      logs: [
        _log('Читать', '2026-12-14'),
        _log('Читать', '2026-12-15'),
        _log('Читать', '2026-12-16'),
      ],
      tasks: [
        _task('t1', dueDay: '2026-12-16', done: true),
        _task('t2', dueDay: '2026-12-16'),
      ],
      goals: [
        _goal('g1', progress: 40),
        _goal('g2', progress: 100, target: 100), // завершённая — не в среднем
      ],
    );

    expect(stats.hasData, isTrue);
    // Пн-Ср: 3 привычки выполнены из 3 + 1 задача из 2 запланированных.
    expect(stats.weekPercent, 80);
    expect(stats.bestStreak, 3);
    // Средний прогресс только активных целей.
    expect(stats.goalsPercent, 40);
    expect(stats.activeDays28, 3);

    // 3 дня по 4 очка: 12 очков из 28 до второго уровня.
    expect(stats.level, 1);
    expect(stats.levelProgress, closeTo(12 / 28, 0.0001));
  });

  test('уровень 4 при полной активности и прогресс на границе', () {
    final logs = [
      for (var i = 0; i < 28; i++)
        _log('Читать', dayKey(addDays(today, -i))),
    ];
    final stats = computeQuickStats(
      today: today,
      habits: [_habit('Читать')],
      logs: logs,
      tasks: const [],
      goals: const [],
    );
    expect(stats.activeDays28, 28);
    expect(stats.level, 4);
    expect(stats.levelProgress, 1);
  });

  test('уровень 2 ровно на 28 очках', () {
    final logs = [
      // 7 дней по 4 очка = 28.
      for (var i = 0; i < 7; i++)
        _log('Читать', dayKey(addDays(today, -i))),
    ];
    final stats = computeQuickStats(
      today: today,
      habits: [_habit('Читать')],
      logs: logs,
      tasks: const [],
      goals: const [],
    );
    expect(stats.level, 2);
    expect(stats.levelProgress, 0);
  });
}
