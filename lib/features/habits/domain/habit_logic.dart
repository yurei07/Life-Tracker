import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';

String logId(String habitId, String day) => '$habitId:$day';

bool isDueOn(Habit habit, DateTime date) {
  return switch (habit.scheduleKind) {
    ScheduleKind.daily || ScheduleKind.weekly => true,
    ScheduleKind.weekdays => ((habit.weekdays >> (date.weekday - 1)) & 1) == 1,
  };
}

/// Учитывается ли привычка в дневном плане «сделано/должно».
/// Недельная привычка («N раз в неделю») не «должна» в конкретный день:
/// она не тянет дневной процент вниз, а её выполнение за день
/// засчитывается позитивно (факт отметки в этот день).
bool countsTowardDay(Habit habit, DateTime date) =>
    isDueOn(habit, date) && habit.scheduleKind != ScheduleKind.weekly;

/// Уровень сложности привычки: какая норма действует для счётчика.
enum HabitDifficulty { min, norm, max }

HabitDifficulty habitDifficultyOf(Habit habit) {
  for (final value in HabitDifficulty.values) {
    if (value.name == habit.difficulty) return value;
  }
  return HabitDifficulty.norm;
}

/// Действующая норма счётчика; незаполненные пороги равны обычной норме.
double effectiveTarget(Habit habit) {
  return switch (habitDifficultyOf(habit)) {
    HabitDifficulty.min => habit.minTarget ?? habit.target,
    HabitDifficulty.norm => habit.target,
    HabitDifficulty.max => habit.maxTarget ?? habit.target,
  };
}

bool isCompleted(Habit habit, HabitLog? log) {
  if (log == null || log.status != LogStatus.done) return false;
  return habit.kind == HabitKind.check || log.value >= effectiveTarget(habit);
}

bool isFrozen(HabitLog? log) => log?.status == LogStatus.frozen;

HabitLog? logFor(Iterable<HabitLog> logs, String habitId, String day) {
  for (final log in logs) {
    if (log.habitId == habitId && log.day == day) return log;
  }
  return null;
}

Map<String, HabitLog> indexByDay(Iterable<HabitLog> logs) {
  return {for (final log in logs) log.day: log};
}

/// Можно ли заморозить день: заморозка сохраняет серию при пропуске.
/// Лимит заморозок за неделю настраивается ([limitPerWeek], «grace days»);
/// используется не больше — более ранние заморозки уже израсходованы.
bool canFreeze(
  Habit habit,
  Iterable<HabitLog> logs,
  DateTime date, {
  int limitPerWeek = 1,
}) {
  if (habit.scheduleKind == ScheduleKind.weekly || !isDueOn(habit, date)) {
    return false;
  }
  final byDay = indexByDay(logs.where((log) => log.habitId == habit.id));
  final current = byDay[dayKey(date)];
  if (isFrozen(current) || isCompleted(habit, current)) return false;

  final weekStart = startOfWeek(date);
  final weekEnd = addDays(weekStart, 7);
  final frozenThisWeek = byDay.values.where((log) {
    final day = parseDayKey(log.day);
    return log.status == LogStatus.frozen &&
        !day.isBefore(weekStart) &&
        day.isBefore(weekEnd);
  });
  return frozenThisWeek.length < limitPerWeek.clamp(1, 7);
}

class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.weekDone,
    required this.rate30,
  });

  final int currentStreak;
  final int bestStreak;
  final int weekDone;
  final double? rate30;
}

HabitStats computeStats(Habit habit, Iterable<HabitLog> logs, DateTime now) {
  final today = dayOf(now);
  final start = parseDayKey(habit.createdDay);
  final byDay = indexByDay(logs.where((log) => log.habitId == habit.id));
  if (habit.scheduleKind == ScheduleKind.weekly) {
    return _weeklyStats(habit, byDay, start, today);
  }
  return _dailyStats(habit, byDay, start, today);
}

HabitStats _dailyStats(
  Habit habit,
  Map<String, HabitLog> byDay,
  DateTime start,
  DateTime today,
) {
  final todayKey = dayKey(today);

  // Сегодняшний день, который ещё не отмечен, серию не ломает.
  var current = 0;
  for (var day = today; !day.isBefore(start); day = addDays(day, -1)) {
    if (!isDueOn(habit, day)) continue;
    final log = byDay[dayKey(day)];
    if (isCompleted(habit, log)) {
      current++;
    } else if (!isFrozen(log) && dayKey(day) != todayKey) {
      break;
    }
  }

  var best = 0;
  var run = 0;
  for (var day = start; !day.isAfter(today); day = addDays(day, 1)) {
    if (!isDueOn(habit, day)) continue;
    final log = byDay[dayKey(day)];
    if (isCompleted(habit, log)) {
      run++;
      if (run > best) best = run;
    } else if (!isFrozen(log) && dayKey(day) != todayKey) {
      run = 0;
    }
  }

  var due = 0;
  var done = 0;
  for (var i = 0; i < 30; i++) {
    final day = addDays(today, -i);
    if (day.isBefore(start) || !isDueOn(habit, day)) continue;
    final log = byDay[dayKey(day)];
    if (isFrozen(log)) continue;
    final completed = isCompleted(habit, log);
    if (!completed && dayKey(day) == todayKey) continue;
    due++;
    if (completed) done++;
  }

  return HabitStats(
    currentStreak: current,
    bestStreak: best > current ? best : current,
    weekDone: 0,
    rate30: due == 0 ? null : done / due,
  );
}

HabitStats _weeklyStats(
  Habit habit,
  Map<String, HabitLog> byDay,
  DateTime start,
  DateTime today,
) {
  final thisWeek = startOfWeek(today);
  final firstWeek = startOfWeek(start);
  final target = habit.timesPerWeek;

  int completionsIn(DateTime weekStart) {
    var count = 0;
    for (var i = 0; i < 7; i++) {
      if (isCompleted(habit, byDay[dayKey(addDays(weekStart, i))])) count++;
    }
    return count;
  }

  var current = 0;
  for (
    var week = thisWeek;
    !week.isBefore(firstWeek);
    week = addDays(week, -7)
  ) {
    if (completionsIn(week) >= target) {
      current++;
    } else if (week != thisWeek) {
      break;
    }
  }

  var best = 0;
  var run = 0;
  for (var week = firstWeek; !week.isAfter(thisWeek); week = addDays(week, 7)) {
    if (completionsIn(week) >= target) {
      run++;
      if (run > best) best = run;
    } else if (week != thisWeek) {
      run = 0;
    }
  }

  return HabitStats(
    currentStreak: current,
    bestStreak: best > current ? best : current,
    weekDone: completionsIn(thisWeek),
    rate30: null,
  );
}
