import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

final homeWidgetSyncProvider = Provider<HomeWidgetService>((ref) {
  final service = HomeWidgetService(ref);
  ref.listen(tasksStreamProvider, (_, _) => service.update());
  ref.listen(habitsStreamProvider, (_, _) => service.update());
  ref.listen(habitLogsStreamProvider, (_, _) => service.update());
  ref.listen(localeProvider, (_, _) => service.update());
  service.update();
  return service;
});

/// Sends a compact, already-localized snapshot to the native Android widget.
class HomeWidgetService {
  HomeWidgetService(this._ref);

  final Ref _ref;
  static const _channel = MethodChannel('life_tracker/home_widget');

  Future<void> update() async {
    if (!Platform.isAndroid) return;

    final locale = _ref.read(localeProvider).languageCode;
    final english = locale == 'en';
    final now = DateTime.now();
    final today = dayOf(now);
    final todayKey = dayKey(today);
    final tasks = _ref.read(tasksStreamProvider).value ?? const <Task>[];
    final habits = _ref.read(habitsStreamProvider).value ?? const <Habit>[];
    final logs = _ref.read(habitLogsStreamProvider).value ?? const <HabitLog>[];

    final pending = tasks
        .where(
          (task) =>
              task.deletedAt == null &&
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

    final dueHabits = habits
        .where((habit) => isDueOn(habit, today))
        .toList(growable: false);
    final doneHabits = dueHabits
        .where((habit) => isCompleted(habit, logFor(logs, habit.id, todayKey)))
        .length;

    final taskLines = [
      for (var index = 0; index < pending.length && index < 3; index++)
        _taskLine(pending[index], today, english),
    ];

    final summary = english
        ? '${pending.length} tasks · habits $doneHabits/${dueHabits.length}'
        : '${pending.length} задач · привычки $doneHabits/${dueHabits.length}';
    final dateText = DateFormat.MMMMEEEEd(locale).format(today);
    final emptyText = english
        ? 'All tasks are done. Breathe.'
        : 'Все задачи выполнены. Выдохни.';
    final footer = english
        ? 'Life Tracker · ${DateFormat.Hm(locale).format(now)}'
        : 'Life Tracker · ${DateFormat.Hm(locale).format(now)}';

    try {
      await _channel.invokeMethod<void>('update', <String, Object?>{
        'date': dateText,
        'summary': summary,
        'empty': emptyText,
        'footer': footer,
        'tasks': taskLines,
      });
    } on MissingPluginException {
      // The channel is unavailable in tests and on non-Android embeddings.
    } on PlatformException {
      // A widget update must never interrupt task editing in the app.
    }
  }

  String _taskLine(Task task, DateTime today, bool english) {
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
    final text = '$prefix${task.title}';
    return text.length > 62 ? '${text.substring(0, 61)}…' : text;
  }
}
