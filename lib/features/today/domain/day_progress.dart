import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';

/// Прогресс дня: задачи и (опционально) привычки, актуальные на сегодня.
/// Пустой день не ломается: [percent] равен 0, а [hasPlan] показывает,
/// был ли вообще план.
class DayProgress {
  const DayProgress({
    required this.tasksDone,
    required this.tasksTotal,
    required this.habitsDone,
    required this.habitsTotal,
    required this.includeHabits,
  });

  final int tasksDone;
  final int tasksTotal;
  final int habitsDone;
  final int habitsTotal;
  final bool includeHabits;

  int get done => tasksDone + (includeHabits ? habitsDone : 0);

  int get total => tasksTotal + (includeHabits ? habitsTotal : 0);

  /// Процент 0–100; при пустом плане — 0 (деления на ноль нет).
  int get percent =>
      total == 0 ? 0 : (done * 100 / total).round().clamp(0, 100);

  bool get hasPlan => total > 0;

  bool get allDone => hasPlan && done == total;
}

/// Считает прогресс логического дня.
///
/// Задачи: не удалённые, относящиеся к дню (без даты или с датой дня —
/// как на главной). Привычки: «должные» сегодня (`countsTowardDay`), а
/// также недельные («N раз в неделю»), пока их недельная норма не закрыта.
/// Недельная привычка входит в план дня как незавершённая, а после
/// выполнения недельной нормы из плана уходит.
DayProgress computeDayProgress({
  required List<Task> tasks,
  required List<Habit> habits,
  required List<HabitLog> logs,
  required DateTime today,
  required bool includeHabits,
}) {
  final key = dayKey(today);
  final todayTasks = tasks
      .where(
        (task) =>
            task.deletedAt == null &&
            (task.dueDay == null || task.dueDay == key),
      )
      .toList();
  final tasksDone = todayTasks.where((task) => task.done).length;

  final dueHabits = <Habit>[];
  for (final habit in habits) {
    if (habit.scheduleKind == ScheduleKind.weekly) {
      final stats = computeStats(habit, logs, today);
      if (stats.weekDone < habit.timesPerWeek) dueHabits.add(habit);
    } else if (countsTowardDay(habit, today)) {
      dueHabits.add(habit);
    }
  }
  final habitsDone = dueHabits
      .where(
        (habit) =>
            habit.scheduleKind != ScheduleKind.weekly &&
            isCompleted(habit, logFor(logs, habit.id, key)),
      )
      .length;

  return DayProgress(
    tasksDone: tasksDone,
    tasksTotal: todayTasks.length,
    habitsDone: habitsDone,
    habitsTotal: dueHabits.length,
    includeHabits: includeHabits,
  );
}
