import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';

class TaskDueLabel {
  const TaskDueLabel(this.text, {this.overdue = false});

  final String text;
  final bool overdue;
}

/// [today] — логический «сегодня» (todayProvider); вызыватели, у которых
/// нет ref, могут не передавать его.
TaskDueLabel? taskDueLabel(BuildContext context, Task task, {DateTime? today}) {
  final dueDay = task.dueDay;
  if (dueDay == null) return null;
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final due = parseDayKey(dueDay);
  final current = dayOf(today ?? DateTime.now());
  if (due == current) return TaskDueLabel(l10n.tasksDueToday);
  if (due == addDays(current, 1)) return TaskDueLabel(l10n.tasksDueTomorrow);
  if (due.isBefore(current)) {
    return TaskDueLabel(
      '${l10n.tasksOverdue} · ${DateFormat.MMMd(locale).format(due)}',
      overdue: true,
    );
  }
  return TaskDueLabel(DateFormat.MMMEd(locale).format(due));
}
