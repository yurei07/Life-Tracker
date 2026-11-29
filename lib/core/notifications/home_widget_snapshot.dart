import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';

/// Everything the Android widget shows, computed once from app data.
/// Percent values are -1 when nothing was planned for that day.
Map<String, Object?> buildWidgetSnapshot({
  required DateTime now,
  required List<Task> tasks,
  required List<Habit> habits,
  required List<HabitLog> logs,
  required bool english,
  required String localeTag,
}) {
  final today = dayOf(now);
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
