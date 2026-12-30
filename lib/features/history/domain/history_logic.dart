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
/// [shiftMinutes] moves night completions to the previous logical day.
DateTime? taskCompletionDay(Task task, {int shiftMinutes = 0}) {
  if (!task.done) return null;
  return logicalDayOf(
    task.completedAt ?? task.updatedAt,
    shiftMinutes: shiftMinutes,
  );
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

/// Недели годовой сетки, над которыми ставится подпись месяца:
/// первая колонка и колонки, содержащие 1-е число нового месяца
/// (конвенция GitHub — подпись не съезжает вправо при старте месяца
/// с вторника–воскресенья). Значение — номер месяца (1–12).
Map<int, int> yearHeatmapMonthWeeks(DateTime firstDay, int weeks) {
  final labels = <int, int>{};
  var lastMonth = -1;
  for (var week = 0; week < weeks; week++) {
    final monday = addDays(firstDay, week * 7);
    var month = monday.month;
    for (var d = 0; d < 7; d++) {
      final day = addDays(monday, d);
      if (day.day == 1) {
        month = day.month;
        break;
      }
    }
    if (week == 0) month = monday.month;
    if (month != lastMonth) {
      lastMonth = month;
      labels[week] = month;
    }
  }
  return labels;
}

/// Уровень активности 0–4 для годовой сетки: null — за день ничего
/// не было запланировано, 1–4 — по четвертям процента выполнения.
int activityLevel(int? percent) {
  if (percent == null) return 0;
  if (percent < 25) return 1;
  if (percent < 50) return 2;
  if (percent < 75) return 3;
  return 4;
}

class WeeklyReview {
  const WeeklyReview({
    required this.percent,
    required this.bestDay,
    required this.bestDayPercent,
    required this.prevPercent,
    required this.habitsDone,
    required this.habitsDue,
    required this.tasksDone,
  });

  /// Процент выполнения плана за текущую неделю (null — плана не было).
  final int? percent;

  /// Лучший день недели по проценту (null — не было ни одного дня с планом).
  final DateTime? bestDay;
  final int? bestDayPercent;

  /// Процент за прошлую неделю — для сравнения динамики.
  final int? prevPercent;

  final int habitsDone;
  final int habitsDue;
  final int tasksDone;

  /// Динамика к прошлой неделе в процентах; null, если сравнивать не с чем.
  int? get delta {
    if (percent == null || prevPercent == null) return null;
    return percent! - prevPercent!;
  }
}

/// Сводка за текущую неделю (с понедельника) с сравнением с прошлой.
/// Будущие дни недели не учитываются.
WeeklyReview buildWeeklyReview({
  required DateTime today,
  required DaySummary Function(DateTime day) summaryFor,
}) {
  int planDone = 0;
  int planTotal = 0;
  int habitsDone = 0;
  int habitsDue = 0;
  int tasksDone = 0;
  int? bestPercent;
  DateTime? bestDay;

  final weekStart = startOfWeek(today);
  for (var i = 0; i < 7; i++) {
    final day = addDays(weekStart, i);
    if (day.isAfter(today)) break;
    final summary = summaryFor(day);
    planDone += summary.planDone;
    planTotal += summary.planTotal;
    habitsDone += summary.habitsDone;
    habitsDue += summary.habitsDue;
    tasksDone += summary.doneTasks.length;
    if (summary.percent != null &&
        (bestPercent == null || summary.percent! > bestPercent)) {
      bestPercent = summary.percent;
      bestDay = day;
    }
  }
  final current = planTotal == 0
      ? null
      : (planDone * 100 / planTotal).round().clamp(0, 100);

  int prevDone = 0;
  int prevTotal = 0;
  for (var i = 0; i < 7; i++) {
    final summary = summaryFor(addDays(weekStart, -7 + i));
    prevDone += summary.planDone;
    prevTotal += summary.planTotal;
  }
  final previous = prevTotal == 0
      ? null
      : (prevDone * 100 / prevTotal).round().clamp(0, 100);

  return WeeklyReview(
    percent: current,
    bestDay: bestDay,
    bestDayPercent: bestPercent,
    prevPercent: previous,
    habitsDone: habitsDone,
    habitsDue: habitsDue,
    tasksDone: tasksDone,
  );
}
