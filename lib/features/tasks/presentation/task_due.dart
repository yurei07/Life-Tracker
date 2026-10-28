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

TaskDueLabel? taskDueLabel(BuildContext context, Task task) {
  final dueDay = task.dueDay;
  if (dueDay == null) return null;
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final due = parseDayKey(dueDay);
  final today = dayOf(DateTime.now());
  if (due == today) return TaskDueLabel(l10n.tasksDueToday);
  if (due == addDays(today, 1)) return TaskDueLabel(l10n.tasksDueTomorrow);
  if (due.isBefore(today)) {
    return TaskDueLabel(
      '${l10n.tasksOverdue} · ${DateFormat.MMMd(locale).format(due)}',
      overdue: true,
    );
  }
  return TaskDueLabel(DateFormat.MMMEd(locale).format(due));
}
