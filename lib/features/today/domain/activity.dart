import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';

const activityWeeks = 12;

DateTime activityGridStart(DateTime today) =>
    addDays(startOfWeek(today), -(activityWeeks - 1) * 7);

class DayActivity {
  const DayActivity({
    required this.habitsDue,
    required this.habitsDone,
    required this.habitProgress,
    required this.tasksDone,
  });

  final int habitsDue;
  final int habitsDone;
  final double habitProgress;
  final int tasksDone;

  int get habitLevel {
    if (habitsDue == 0 || habitProgress == 0) return 0;
    return (habitProgress / habitsDue * 4).ceil().clamp(1, 4);
  }

  int get taskLevel => tasksDone.clamp(0, 4);

  int get level => habitLevel > taskLevel ? habitLevel : taskLevel;
}

DayActivity computeDayActivity({
  required DateTime day,
  required Iterable<Habit> habits,
  required Iterable<HabitLog> logs,
  required int tasksDone,
}) {
  final target = dayOf(day);
  final logsByHabit = {for (final log in logs) log.habitId: log};
  var due = 0;
  var done = 0;
  var progress = 0.0;
  for (final habit in habits) {
    if (target.isBefore(parseDayKey(habit.createdDay))) continue;
    final log = logsByHabit[habit.id];
    final completed = isCompleted(habit, log);
    if (habit.scheduleKind == ScheduleKind.weekly) {
      if (!completed) continue;
      due++;
      done++;
      progress += 1;
      continue;
    }
    if (!isDueOn(habit, target)) continue;
    due++;
    if (completed) {
      done++;
      progress += 1;
    } else if (isFrozen(log)) {
      done++;
      progress += 1;
    } else if (log != null && log.status == LogStatus.done) {
      final norm = effectiveTarget(habit);
      if (norm > 0) progress += (log.value / norm).clamp(0.0, 1.0);
    }
  }
  return DayActivity(
    habitsDue: due,
    habitsDone: done,
    habitProgress: progress,
    tasksDone: tasksDone,
  );
}

Map<String, int> completedTasksByDay(
  Iterable<Task> tasks, {
  int shiftMinutes = 0,
}) {
  final byDay = <String, int>{};
  for (final task in tasks) {
    final day = taskCompletionDay(task, shiftMinutes: shiftMinutes);
    if (day != null) byDay[dayKey(day)] = (byDay[dayKey(day)] ?? 0) + 1;
  }
  return byDay;
}

List<Task> tasksCompletedOn(
  Iterable<Task> tasks,
  DateTime day, {
  int shiftMinutes = 0,
}) {
  final target = dayOf(day);
  return [
    for (final task in tasks)
      if (taskCompletionDay(task, shiftMinutes: shiftMinutes) == target) task,
  ];
}
