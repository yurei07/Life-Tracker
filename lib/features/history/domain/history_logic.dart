import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';

class DaySummary {
  const DaySummary({
    required this.day,
    required this.habitsDue,
    required this.habitsDone,
    required this.doneHabitNames,
    required this.doneTasks,
    required this.plannedTasks,
    required this.notesTouched,
    required this.goalsUpdated,
  });

  final DateTime day;
  final int habitsDue;
  final int habitsDone;
  final List<String> doneHabitNames;
  final List<Task> doneTasks;
  final int plannedTasks;
  final List<Note> notesTouched;
  final List<Goal> goalsUpdated;

  int get total =>
      habitsDone + doneTasks.length + notesTouched.length + goalsUpdated.length;

  int get taskTotal =>
      plannedTasks > doneTasks.length ? plannedTasks : doneTasks.length;

  int get planTotal => habitsDue + taskTotal;

  int get planDone => habitsDone + doneTasks.length;

  /// Share of planned habits and tasks that were done, or null if nothing
  /// was planned for the day.
  int? get percent {
    if (planTotal == 0) return null;
    return (planDone * 100 / planTotal).round().clamp(0, 100);
  }
}

class DayDiff {
  const DayDiff({
    required this.habits,
    required this.tasks,
    required this.notes,
    required this.goals,
  });

  final int habits;
  final int tasks;
  final int notes;
  final int goals;
}

/// Day a task was completed. Tasks finished before completion dates were
/// stored have no `completedAt`, so their last update is used instead.
DateTime? taskCompletionDay(Task task) {
  if (!task.done) return null;
  return dayOf(task.completedAt ?? task.updatedAt);
}

DaySummary buildDaySummary({
  required DateTime day,
  required List<Habit> habits,
  required List<HabitLog> logs,
  required List<Task> tasks,
  required List<Note> notes,
  required List<Goal> goals,
}) {
  final target = dayOf(day);
  final key = dayKey(target);
  final logsByHabit = {
    for (final log in logs)
      if (log.day == key) log.habitId: log,
  };
  final due = habits.where((habit) => countsTowardDay(habit, target)).toList();
  final doneHabits = due
      .where((habit) => isCompleted(habit, logsByHabit[habit.id]))
      .toList();
  // Недельные привычки не «должны» в день, но отметка этого дня зачитывается.
  final weeklyDone = habits
      .where(
        (habit) =>
            habit.scheduleKind == ScheduleKind.weekly &&
            isCompleted(habit, logsByHabit[habit.id]),
      )
      .toList();
  return DaySummary(
    day: target,
    habitsDue: due.length,
    habitsDone: doneHabits.length,
    doneHabitNames: [
      for (final habit in [...doneHabits, ...weeklyDone]) habit.name,
    ],
    doneTasks: [
      for (final task in tasks)
        if (taskCompletionDay(task) == target) task,
    ],
    plannedTasks: tasks.where((task) => task.dueDay == key).length,
    notesTouched: [
      for (final note in notes)
        if (dayOf(note.updatedAt) == target) note,
    ],
    goalsUpdated: [
      for (final goal in goals)
        if (dayOf(goal.updatedAt) == target) goal,
    ],
  );
}

DayDiff diffDays(DaySummary current, DaySummary other) {
  return DayDiff(
    habits: current.habitsDone - other.habitsDone,
    tasks: current.doneTasks.length - other.doneTasks.length,
    notes: current.notesTouched.length - other.notesTouched.length,
    goals: current.goalsUpdated.length - other.goalsUpdated.length,
  );
}
