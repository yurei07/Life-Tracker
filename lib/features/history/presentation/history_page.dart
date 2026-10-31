import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  late DateTime _day = addDays(dayOf(DateTime.now()), -1);

  Future<void> _pickDate() async {
    final today = dayOf(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null) setState(() => _day = dayOf(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final habits = ref.watch(habitsStreamProvider).value ?? const <Habit>[];
    final logs = ref.watch(habitLogsStreamProvider).value ?? const <HabitLog>[];
    final tasks = ref.watch(tasksStreamProvider).value ?? const <Task>[];
    final notes = ref.watch(notesStreamProvider).value ?? const <Note>[];
    final goals = ref.watch(goalsStreamProvider).value ?? const <Goal>[];

    DaySummary summaryFor(DateTime day) => buildDaySummary(
      day: day,
      habits: habits,
      logs: logs,
      tasks: tasks,
      notes: notes,
      goals: goals,
    );

    final today = dayOf(DateTime.now());
    final current = summaryFor(_day);
    final previous = summaryFor(addDays(_day, -1));
    final week = summaryFor(addDays(_day, -7));
    final recentDays = [
      for (var i = 0; i <= 14; i++) summaryFor(addDays(today, -i)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.navToday),
                selected: _day == today,
                onSelected: (_) => setState(() => _day = today),
              ),
              ChoiceChip(
                label: Text(l10n.historyYesterday),
                selected: _day == addDays(today, -1),
                onSelected: (_) => setState(() => _day = addDays(today, -1)),
              ),
              ChoiceChip(
                label: Text(l10n.historyWeekAgo),
                selected: _day == addDays(today, -7),
                onSelected: (_) => setState(() => _day = addDays(today, -7)),
              ),
              ActionChip(
                avatar: const Icon(Icons.calendar_today, size: 16),
                label: Text(l10n.historyPickDate),
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            DateFormat.yMMMMEEEEd(locale).format(_day),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          _SummaryCard(summary: current),
          const SizedBox(height: 12),
          _DiffCard(
            title: l10n.historyComparePrevious,
            diff: diffDays(current, previous),
          ),
          const SizedBox(height: 8),
          _DiffCard(
            title: l10n.historyCompareWeek,
            diff: diffDays(current, week),
          ),
          const SizedBox(height: 12),
          _LastDaysList(days: recentDays),
          if (current.total == 0) ...[
            const SizedBox(height: 16),
            Text(l10n.historyEmpty, style: theme.textTheme.bodyMedium),
          ],
          if (current.doneTasks.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.historyDoneTasksTitle, style: theme.textTheme.titleSmall),
            for (final task in current.doneTasks)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check_circle_outline),
                title: Text(task.title),
              ),
          ],
          if (current.doneHabitNames.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l10n.historyDoneHabitsTitle,
              style: theme.textTheme.titleSmall,
            ),
            for (final name in current.doneHabitNames)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check),
                title: Text(name),
              ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final DaySummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.historyHabitsLine(summary.habitsDone, summary.habitsDue)),
            const SizedBox(height: 6),
            Text(l10n.historyTasksLine(summary.doneTasks.length)),
            const SizedBox(height: 6),
            Text(l10n.historyNotesLine(summary.notesTouched.length)),
            const SizedBox(height: 6),
            Text(l10n.historyGoalsLine(summary.goalsUpdated.length)),
          ],
        ),
      ),
    );
  }
}

class _DiffCard extends StatelessWidget {
  const _DiffCard({required this.title, required this.diff});

  final String title;
  final DayDiff diff;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                Text('${l10n.historyDiffHabits} ${_signed(diff.habits)}'),
                Text('${l10n.historyDiffTasks} ${_signed(diff.tasks)}'),
                Text('${l10n.historyDiffNotes} ${_signed(diff.notes)}'),
                Text('${l10n.historyDiffGoals} ${_signed(diff.goals)}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _signed(int value) {
    if (value > 0) return '+$value';
    if (value == 0) return '±0';
    return '$value';
  }
}

String _signedDiff(int value) {
  if (value > 0) return '+$value';
  if (value == 0) return '±0';
  return '$value';
}

class _LastDaysList extends StatelessWidget {
  const _LastDaysList({required this.days});

  final List<DaySummary> days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.historyLastDays, style: theme.textTheme.titleSmall),
            for (var i = 0; i < days.length - 1; i++) ...[
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateFormat.MMMEd(locale).format(days[i].day)),
                        const SizedBox(height: 4),
                        Text(
                          l10n.historyDayRow(
                            days[i].habitsDone,
                            days[i].habitsDue,
                            days[i].doneTasks.length,
                            days[i].notesTouched.length,
                            days[i].goalsUpdated.length,
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _signedDiff(days[i].total - days[i + 1].total),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
