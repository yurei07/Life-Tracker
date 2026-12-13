import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';

/// Everything the Android widget shows, computed once from app data.
/// Percent values are -1 when nothing was planned for that day.
Map<String, Object?> buildWidgetSnapshot({
  required DateTime now,
  required List<Task> tasks,
  required List<Habit> habits,
  required List<HabitLog> logs,
  List<HabitSlot> slots = const [],
  required bool english,
  required String localeTag,
  int dayShiftMinutes = 0,
}) {
  final today = logicalDayOf(now, shiftMinutes: dayShiftMinutes);
  final todayKey = dayKey(today);

  DaySummary summaryFor(DateTime day) => buildDaySummary(
    day: day,
    habits: habits,
    logs: logs,
    tasks: tasks,
    notes: const [],
    goals: const [],
  );

  final todaySummary = summaryFor(today);
  final pending = tasks
      .where(
        (task) =>
            !task.done &&
            (task.dueDay == null || task.dueDay!.compareTo(todayKey) <= 0),
      )
      .toList();
  pending.sort((a, b) {
    final first = a.dueDay ?? '9999-99-99';
    final second = b.dueDay ?? '9999-99-99';
    final dayCompare = first.compareTo(second);
    if (dayCompare != 0) return dayCompare;
    return (a.dueTime ?? '99:99').compareTo(b.dueTime ?? '99:99');
  });

  final week = [
    for (var i = 6; i >= 0; i--) summaryFor(addDays(today, -i)).percent ?? -1,
  ];
  final weekLabels = [
    for (var i = 6; i >= 0; i--)
      DateFormat.E(localeTag).format(addDays(today, -i)).substring(0, 2),
  ];

  final summary = english
      ? '${pending.length} tasks · habits '
            '${todaySummary.habitsDone}/${todaySummary.habitsDue}'
      : '${pending.length} задач · привычки '
            '${todaySummary.habitsDone}/${todaySummary.habitsDue}';

  final slotLine = _todaySlotLine(
    habits: habits,
    slots: slots,
    logs: logs,
    today: today,
    english: english,
  );

  return {
    'date': DateFormat.MMMMEEEEd(localeTag).format(today),
    'summary': summary,
    'percent': todaySummary.percent ?? -1,
    'planDone': todaySummary.planDone,
    'planTotal': todaySummary.planTotal,
    'week': week,
    'weekLabels': weekLabels,
    'empty': english
        ? 'All tasks are done. Breathe.'
        : 'Все задачи выполнены. Выдохни.',
    'slot': slotLine,
    'footer': 'Life Tracker · ${DateFormat.Hm(localeTag).format(now)}',
    'tasks': [
      for (var index = 0; index < pending.length && index < 3; index++)
        _taskEntry(pending[index], today, english),
    ],
  };
}

Map<String, Object?> _taskEntry(Task task, DateTime today, bool english) {
  var prefix = '';
  final dueDay = task.dueDay;
  if (dueDay != null) {
    final due = parseDayKey(dueDay);
    if (due.isBefore(today)) {
      prefix = english ? 'Overdue · ' : 'Просрочено · ';
    } else if (task.dueTime != null && task.dueTime!.isNotEmpty) {
      prefix = '${task.dueTime} · ';
    }
  }
  var text = '$prefix${task.title}';
  if (text.length > 62) text = '${text.substring(0, 61)}…';
  return {'id': task.id, 'title': text, 'done': task.done};
}

String _todaySlotLine({
  required List<Habit> habits,
  required List<HabitSlot> slots,
  required List<HabitLog> logs,
  required DateTime today,
  required bool english,
}) {
  if (slots.isEmpty || habits.isEmpty) return '';
  final byHabit = {for (final habit in habits) habit.id: habit};
  final todayKey = dayKey(today);
  final todays = slots
      .where((slot) => slot.deletedAt == null && slot.weekday == today.weekday)
      .toList()
    ..sort((a, b) => (a.time ?? '99:99').compareTo(b.time ?? '99:99'));
  for (final slot in todays) {
    final habit = byHabit[slot.habitId];
    if (habit == null) continue;
    final log = logFor(logs, habit.id, todayKey);
    if (isCompleted(habit, log)) continue;
    final prefix = slot.time == null ? '' : '${slot.time} · ';
    final topic = slot.topic.trim();
    final tail = topic.isEmpty ? habit.name : '${habit.name} — $topic';
    var line = '$prefix$tail';
    if (line.length > 64) line = '${line.substring(0, 63)}…';
    return english ? 'Next: $line' : 'Слот: $line';
  }
  return '';
}
