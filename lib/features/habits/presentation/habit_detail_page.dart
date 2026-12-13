import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_form_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/document/document_block.dart';

class HabitDetailPage extends ConsumerWidget {
  const HabitDetailPage({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsStreamProvider);
    final logsAsync = ref.watch(habitLogsStreamProvider);
    final subtasks = ref.watch(habitSubtasksStreamProvider).value ?? const [];
    final slots = ref.watch(habitSlotsStreamProvider).value ?? const [];
    final habits = habitsAsync.value;
    final logs = logsAsync.value;
    if (habits == null || logs == null) {
      return Scaffold(
        body: loadingOrError(habitsAsync.error ?? logsAsync.error),
      );
    }
    final habit = _findHabit(habits, habitId);
    if (habit == null) {
      // Привычка исчезла (удалена на другом устройстве или отменено удаление).
      final l10n = context.l10n;
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.habitDeleted)),
      );
    }
    return _HabitDetailView(
      habit: habit,
      logs: logs,
      subtasks: subtasks.where((item) => item.habitId == habit.id).toList(),
      slots: slots.where((item) => item.habitId == habit.id).toList(),
    );
  }
}

class _HabitDetailView extends ConsumerWidget {
  const _HabitDetailView({
    required this.habit,
    required this.logs,
    required this.subtasks,
    required this.slots,
  });

  final Habit habit;
  final List<HabitLog> logs;
  final List<HabitSubtask> subtasks;
  final List<HabitSlot> slots;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final repo = ref.read(habitRepositoryProvider);
    final now = ref.watch(todayProvider);
    final freezeLimit = ref.watch(freezeLimitProvider);
    final today = dayOf(now);
    final todayKey = dayKey(today);
    final stats = computeStats(habit, logs, now);
    final todayLog = logFor(logs, habit.id, todayKey);
    final completedToday = isCompleted(habit, todayLog);
    final todayValue = (todayLog != null && todayLog.status == LogStatus.done)
        ? todayLog.value
        : 0.0;
    final isWeekly = habit.scheduleKind == ScheduleKind.weekly;
    final isDueToday = isDueOn(habit, today);
    final showFreeze = !isWeekly && isDueToday && !completedToday;
    final freezeAvailable =
        showFreeze && canFreeze(habit, logs, today, limitPerWeek: freezeLimit);

    return Scaffold(
      appBar: AppBar(
        title: Text(habit.name),
        actions: [
          IconButton(
            tooltip: l10n.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => HabitFormPage(habit: habit)),
            ),
          ),
          IconButton(
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, repo, habit),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            scheduleSummary(context, habit),
            style: theme.textTheme.bodyLarge,
          ),
          if (habit.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              habit.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (habit.blocksJson != null) ...[
            const SizedBox(height: 16),
            DocumentView(blocks: decodeDocumentBlocks(habit.blocksJson)),
          ],
          if (subtasks.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              context.l10n.habitItemsTitle,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value:
                  subtasks.where((item) => item.done).length / subtasks.length,
              minHeight: 7,
              borderRadius: BorderRadius.circular(6),
            ),
            for (final subtask in subtasks)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  subtask.title,
                  style: TextStyle(
                    decoration: subtask.done
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                value: subtask.done,
                onChanged: (value) =>
                    repo.setSubtaskDone(subtask.id, value ?? false),
              ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: l10n.statStreak,
                  value: streakText(context, habit, stats.currentStreak),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: l10n.statBest,
                  value: streakText(context, habit, stats.bestStreak),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: isWeekly ? l10n.statThisWeek : l10n.statRate,
                  value: isWeekly
                      ? '${stats.weekDone} / ${habit.timesPerWeek}'
                      : _percent(stats.rate30),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (isDueToday) ...[
            Text(l10n.navToday, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (habit.kind == HabitKind.check)
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  repo.setValue(habit.id, todayKey, completedToday ? 0 : 1);
                },
                icon: Icon(completedToday ? Icons.undo : Icons.check),
                label: Text(
                  completedToday ? l10n.actionUndo : l10n.actionMarkDone,
                ),
              )
            else
              CountControl(
                value: todayValue,
                onChanged: (next) {
                  HapticFeedback.selectionClick();
                  repo.setValue(habit.id, todayKey, next);
                },
              ),
            if (showFreeze) ...[
              const SizedBox(height: 8),
              if (todayLog != null && isFrozen(todayLog))
                OutlinedButton.icon(
                  onPressed: () =>
                      repo.setFrozen(habit, todayKey, frozen: false),
                  icon: const Icon(Icons.ac_unit),
                  label: Text(l10n.actionUnfreeze),
                )
              else if (freezeAvailable)
                OutlinedButton.icon(
                  onPressed: () =>
                      _freezeDay(context, repo, habit, todayKey, freezeLimit),
                  icon: const Icon(Icons.ac_unit),
                  label: Text(l10n.actionFreeze),
                ),
              const SizedBox(height: 4),
              Text(l10n.freezeHint, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 24),
          ],
          if (slots.any((slot) => slot.habitId == habit.id)) ...[
            const SizedBox(height: 24),
            Text(l10n.habitSlotsTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final slot in slots.where(
              (entry) => entry.habitId == habit.id,
            ))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.event, color: Color(habit.color)),
                title: Text([
                  weekdayNames(context)[slot.weekday - 1],
                  slot.topic.trim(),
                ].where((part) => part.isNotEmpty).join(' · ')),
                trailing: slot.time == null
                    ? null
                    : Text(slot.time!, style: theme.textTheme.labelMedium),
              ),
          ],
          Text(l10n.calendarTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _CalendarGrid(
            habit: habit,
            logs: logs,
            today: today,
            onTapDay: habit.kind == HabitKind.check
                ? (day, completed) {
                      HapticFeedback.selectionClick();
                      repo.setValue(habit.id, day, completed ? 0 : 1);
                    }
                : null,
            onLongPressDay: (day) => _showDayActionSheet(
              context,
              repo,
              habit,
              logs,
              day,
              freezeLimit,
            ),
          ),
          const SizedBox(height: 12),
          _legend(context, Color(habit.color)),
          const SizedBox(height: 8),
          Text(
            l10n.checkinHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

Habit? _findHabit(List<Habit> habits, String id) {
  for (final habit in habits) {
    if (habit.id == id) return habit;
  }
  return null;
}

String _percent(double? rate) {
  return rate == null ? '—' : '${(rate * 100).round()}%';
}

Future<void> _confirmDelete(
  BuildContext context,
  HabitRepository repo,
  Habit habit,
) async {
  final l10n = context.l10n;
  // Снекбар с отменой показываем на странице привычек, поэтому мессенджер
  // запоминаем до pop.
  final messenger = ScaffoldMessenger.of(context);
  await repo.deleteHabit(habit.id);
  if (context.mounted) Navigator.of(context).pop();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.habitDeleted),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => repo.restoreHabit(habit.id),
        ),
        duration: const Duration(seconds: 5),
      ),
    );
}

Future<void> _freezeDay(
  BuildContext context,
  HabitRepository repo,
  Habit habit,
  String day,
  int freezeLimit,
) async {
  final ok = await repo.setFrozen(habit, day, frozen: true, limitPerWeek: freezeLimit);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.freezeUsed)));
  }
}

/// Чек-ин за прошедший (или сегодняшний) день: отметить выполнение,
/// проставить значение счётчика или заморозить день. Доменная логика
/// (`canFreeze`) уже разрешает заморозку любого дня недели.
Future<void> _showDayActionSheet(
  BuildContext context,
  HabitRepository repo,
  Habit habit,
  List<HabitLog> logs,
  String day,
  int freezeLimit,
) async {
  final theme = Theme.of(context);
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final date = parseDayKey(day);
  final log = logFor(logs, habit.id, day);
  final completed = isCompleted(habit, log);
  final frozen = isFrozen(log);
  final value = (log != null && log.status == LogStatus.done)
      ? log.value
      : 0.0;
  final isWeekly = habit.scheduleKind == ScheduleKind.weekly;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      void close() => Navigator.of(sheetContext).pop();
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                DateFormat.yMMMMEEEEd(locale).format(date),
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (habit.kind == HabitKind.check)
              ListTile(
                leading: Icon(completed ? Icons.undo : Icons.check),
                title: Text(
                  completed ? l10n.actionUndo : l10n.actionMarkDone,
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  repo.setValue(habit.id, day, completed ? 0 : 1);
                  close();
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.checkinValueLabel),
                trailing: CountControl(
                  value: value,
                  onChanged: (next) {
                    HapticFeedback.selectionClick();
                    repo.setValue(habit.id, day, next);
                  },
                ),
              ),
            if (frozen)
              ListTile(
                leading: const Icon(Icons.ac_unit),
                title: Text(l10n.actionUnfreeze),
                onTap: () {
                  repo.setFrozen(habit, day, frozen: false);
                  close();
                },
              )
            else if (canFreeze(habit, logs, date, limitPerWeek: freezeLimit))
              ListTile(
                leading: const Icon(Icons.ac_unit),
                title: Text(l10n.actionFreeze),
                subtitle: Text(l10n.freezeHint),
                onTap: () async {
                  final ok = await repo.setFrozen(
                    habit,
                    day,
                    frozen: true,
                    limitPerWeek: freezeLimit,
                  );
                  if (!ok && sheetContext.mounted) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      SnackBar(content: Text(l10n.freezeUsed)),
                    );
                    return;
                  }
                  close();
                },
              )
            else if (!isWeekly && isDueOn(habit, date) && !completed)
              ListTile(
                enabled: false,
                leading: Icon(
                  Icons.ac_unit_outlined,
                  color: theme.disabledColor,
                ),
                title: Text(l10n.actionFreeze),
                subtitle: Text(l10n.freezeUsed),
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.habit,
    required this.logs,
    required this.today,
    this.onTapDay,
    this.onLongPressDay,
  });

  final Habit habit;
  final List<HabitLog> logs;
  final DateTime today;
  final void Function(String day, bool completed)? onTapDay;
  final void Function(String day)? onLongPressDay;

  static const _weeks = 12;
  static const _size = 18.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final color = Color(habit.color);
    final byDay = indexByDay(logs.where((log) => log.habitId == habit.id));
    final start = parseDayKey(habit.createdDay);
    final firstDay = addDays(startOfWeek(today), -7 * (_weeks - 1));

    Widget cell(DateTime date) {
      final key = dayKey(date);
      final log = byDay[key];
      final inRange = !date.isAfter(today) && !date.isBefore(start);
      final completed = isCompleted(habit, log);
      final due = isDueOn(habit, date);
      final tooltip = isFrozen(log)
          ? '$key · ${l10n.legendFrozen}'
          : completed
          ? '$key · ${l10n.legendDone}'
          : key;

      Color fill = Colors.transparent;
      if (inRange && !due) {
        fill = scheme.surfaceContainerLow;
      } else if (inRange && completed) {
        fill = color;
      } else if (inRange && isFrozen(log)) {
        fill = scheme.tertiaryContainer;
      } else if (inRange && log != null) {
        fill = color.withValues(alpha: 0.35);
      } else if (inRange) {
        fill = scheme.surfaceContainerHighest;
      }

      final box = Container(
        width: _size,
        height: _size,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(4),
          border: date == today
              ? Border.all(color: scheme.primary, width: 2)
              : null,
        ),
      );

      if (!inRange || !due) {
        return Tooltip(message: tooltip, child: box);
      }
      return Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTapDay == null ? null : () => onTapDay!(key, completed),
          onLongPress: onLongPressDay == null
              ? null
              : () => onLongPressDay!(key),
          child: box,
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var week = 0; week < _weeks; week++)
            Column(
              children: [
                for (var day = 0; day < 7; day++)
                  cell(addDays(firstDay, week * 7 + day)),
              ],
            ),
        ],
      ),
    );
  }
}

Widget _legend(BuildContext context, Color color) {
  final l10n = context.l10n;
  final scheme = Theme.of(context).colorScheme;
  final style = Theme.of(context).textTheme.bodySmall;
  return Wrap(
    spacing: 16,
    runSpacing: 8,
    children: [
      _legendItem(color, l10n.legendDone, style),
      _legendItem(scheme.tertiaryContainer, l10n.legendFrozen, style),
      _legendItem(scheme.surfaceContainerHighest, l10n.legendMissed, style),
    ],
  );
}

Widget _legendItem(Color color, String label, TextStyle? style) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: style),
    ],
  );
}
