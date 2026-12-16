import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/today/domain/activity.dart';

/// Быстрая статистика для главного экрана: неделя, серия, цели,
/// активность за 4 недели и «уровень».
class QuickStats {
  const QuickStats({
    required this.weekPercent,
    required this.bestStreak,
    required this.goalsPercent,
    required this.activeDays28,
    required this.level,
    required this.levelProgress,
    required this.hasData,
  });

  /// Процент выполнения плана за текущую неделю; null — плана не было.
  final int? weekPercent;

  /// Лучшая текущая серия среди привычек.
  final int bestStreak;

  /// Средний прогресс активных целей; null — активных целей нет.
  final int? goalsPercent;

  /// Дней с активностью за последние 4 недели.
  final int activeDays28;

  /// Уровень 1–4: 28 «очков дня» на уровень, всего 112 за 4 недели.
  final int level;

  /// Прогресс до следующего уровня, 0–1.
  final double levelProgress;

  /// Есть ли хоть какая-то активность для статистики.
  final bool hasData;
}

QuickStats computeQuickStats({
  required DateTime today,
  required List<Habit> habits,
  required List<HabitLog> logs,
  required List<Task> tasks,
  required List<Goal> goals,
  int shiftMinutes = 0,
}) {
  DaySummary summaryFor(DateTime day) => buildDaySummary(
    day: day,
    habits: habits,
    logs: logs,
    tasks: tasks,
    notes: const [],
    goals: const [],
  );
  final review = buildWeeklyReview(today: today, summaryFor: summaryFor);

  var bestStreak = 0;
  for (final habit in habits) {
    final streak = computeStats(habit, logs, today).currentStreak;
    if (streak > bestStreak) bestStreak = streak;
  }

  final active = [for (final goal in goals) if (!goalCompleted(goal)) goal];
  final goalsPercent = active.isEmpty
      ? null
      : (active.map(goalPercent).reduce((a, b) => a + b) / active.length)
            .round()
            .clamp(0, 100);

  final logsByDay = <String, List<HabitLog>>{};
  for (final log in logs) {
    logsByDay.putIfAbsent(log.day, () => []).add(log);
  }
  final tasksByDay = completedTasksByDay(tasks, shiftMinutes: shiftMinutes);

  var points = 0;
  var activeDays = 0;
  for (var i = 27; i >= 0; i--) {
    final day = addDays(today, -i);
    final key = dayKey(day);
    final activity = computeDayActivity(
      day: day,
      habits: habits,
      logs: logsByDay[key] ?? const [],
      tasksDone: tasksByDay[key] ?? 0,
    );
    points += activity.level;
    if (activity.level > 0) activeDays++;
  }

  final level = (points ~/ 28 + 1).clamp(1, 4);
  final levelProgress =
      (level >= 4 ? (points - 84) / 28 : (points % 28) / 28).clamp(0.0, 1.0);

  return QuickStats(
    weekPercent: review.percent,
    bestStreak: bestStreak,
    goalsPercent: goalsPercent,
    activeDays28: activeDays,
    level: level,
    levelProgress: levelProgress,
    hasData: logs.isNotEmpty || tasks.any((task) => task.done),
  );
}
