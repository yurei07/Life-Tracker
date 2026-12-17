import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';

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
  final today = DateTime(2026, 12, 16);

  test('уровни: пороги и прогресс между ними', () {
    expect(xpForLevel(1), 0);
    expect(xpForLevel(2), 100);
    expect(xpForLevel(3), 300);
    expect(levelFromXp(0), 1);
    expect(levelFromXp(99), 1);
    expect(levelFromXp(100), 2);
    expect(levelFromXp(299), 2);
    expect(levelFromXp(1000), 5);
    expect(levelProgress(120), (20, 200));
    expect(levelProgress(0), (0, 100));
  });

  test('сезон: 4 активные недели и 5-я — разгрузка', () {
    final epoch = DateTime(2026, 11, 18);
    // День 1 цикла.
    final first = seasonFor(DateTime(2026, 11, 18), epoch);
    expect(first.dayOfCycle, 1);
    expect(first.week, 1);
    expect(first.isRecovery, isFalse);

    // День 29 — начало 5-й недели.
    final recovery = seasonFor(DateTime(2026, 12, 16), epoch);
    expect(recovery.dayOfCycle, 29);
    expect(recovery.week, 5);
    expect(recovery.isRecovery, isTrue);

    // Цикл замыкается: день 36 = день 1 нового цикла.
    final next = seasonFor(DateTime(2026, 12, 23), epoch);
    expect(next.dayOfCycle, 1);
    expect(next.isRecovery, isFalse);

    // Разгрузку можно отключить.
    final off = seasonFor(
      DateTime(2026, 12, 16),
      epoch,
      autoRecovery: false,
    );
    expect(off.isRecovery, isFalse);
  });

  test('ритм: подряд идущие дни с выполненной привычкой', () {
    final logs = [
      _log('h', dayKey(addDays(today, -3))),
      _log('h', dayKey(addDays(today, -2))),
      _log('h', dayKey(addDays(today, -1))),
    ];
    // Сегодня ещё не отмечено — серия не рвётся.
    expect(rhythmDays(logs, today), 3);
    // Вчерашний день как последний — та же серия.
    expect(rhythmDays(logs, addDays(today, -1)), 3);
    expect(rhythmDays(const [], today), 0);
  });

  test('щиты: по одному за 7 дней ритма, с учётом потраченных', () {
    expect(shieldsEarned(6), 0);
    expect(shieldsEarned(7), 1);
    expect(shieldsEarned(35), 5);
    expect(shieldsAvailable(rhythm: 14, spent: 1), 1);
    expect(shieldsAvailable(rhythm: 7, spent: 3), 0);
  });

  test('штраф за день ограничен сверху', () {
    expect(dayPenalty(missedHabits: 0, overdueTasks: 0), 0);
    expect(dayPenalty(missedHabits: 1, overdueTasks: 1), 10);
    // Даже десяток пропусков не снимет больше 25 XP.
    expect(dayPenalty(missedHabits: 10, overdueTasks: 10), 25);
  });

  test('бонус возвращения после паузы от трёх дней', () {
    expect(isReturnDay(today, null), isFalse);
    expect(isReturnDay(today, dayKey(today)), isFalse);
    expect(isReturnDay(today, dayKey(addDays(today, -2))), isFalse);
    expect(isReturnDay(today, dayKey(addDays(today, -3))), isTrue);
    expect(isReturnDay(today, dayKey(addDays(today, -10))), isTrue);
  });
}
