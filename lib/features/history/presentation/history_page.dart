import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/checkin/application/day_entry_providers.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/insights/domain/insight_logic.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/l10n/app_localizations.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  late DateTime _day = dayOf(DateTime.now());

  Future<void> _pickDate() async {
    final today = ref.read(todayProvider);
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

    final today = ref.watch(todayProvider);
    final current = summaryFor(_day);
    final previous = summaryFor(addDays(_day, -1));
    final week = summaryFor(addDays(_day, -7));
    final lastTwoWeeks = [
      for (var i = 13; i >= 0; i--) summaryFor(addDays(today, -i)),
    ];
    final entries =
        ref.watch(dayEntriesStreamProvider).value ?? const <DayEntry>[];
    final review = buildWeeklyReview(today: today, summaryFor: summaryFor);
    final records = [
      for (final entry in entries)
        DayRecord(
          day: parseDayKey(entry.day),
          mood: entry.mood,
          energy: entry.energy,
          sleepHours: entry.sleepHours,
          planPercent: summaryFor(parseDayKey(entry.day)).percent,
        ),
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
          _DayCard(summary: current),
          const SizedBox(height: 12),
          _CompareCard(current: current, previous: previous, week: week),
          const SizedBox(height: 12),
          _ChartCard(
            days: lastTwoWeeks,
            selected: _day,
            onSelect: (day) => setState(() => _day = day),
          ),
          const SizedBox(height: 12),
          _YearHeatmapCard(
            today: today,
            selected: _day,
            summaryFor: summaryFor,
            onSelect: (day) => setState(() => _day = day),
          ),
          const SizedBox(height: 12),
          _WeeklyReviewCard(review: review),
          const SizedBox(height: 12),
          _InsightsCard(records: records),
          const SizedBox(height: 12),
          _TopHabitsCard(habits: habits, logs: logs),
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

class _TopHabitsCard extends ConsumerWidget {
  const _TopHabitsCard({required this.habits, required this.logs});

  final List<Habit> habits;
  final List<HabitLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final rows = <(String, int)>[];
    for (final habit in habits) {
      var count = 0;
      for (var i = 0; i < 30; i++) {
        final day = dayKey(addDays(today, -i));
        if (isCompleted(habit, logFor(logs, habit.id, day))) count++;
      }
      if (count > 0) rows.add((habit.name, count));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    rows.sort((a, b) => b.$2.compareTo(a.$2));
    final max = rows.first.$2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.historyTopHabitsTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        for (final (name, count) in rows.take(5))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: max == 0 ? 0 : count / max,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$count×', style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.summary});

  final DaySummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final percent = summary.percent;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  percent == null ? '—' : '$percent%',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    percent == null
                        ? l10n.historyNoPlan
                        : l10n.historyDaySentence(
                            summary.planDone,
                            summary.planTotal,
                            percent,
                          ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (percent ?? 0) / 100,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            _MetricRow(
              label: l10n.navHabits,
              value: '${summary.habitsDone}/${summary.habitsDue}',
              fraction: summary.habitsDue == 0
                  ? null
                  : summary.habitsDone / summary.habitsDue,
            ),
            _MetricRow(
              label: l10n.navTasks,
              value: '${summary.doneTasks.length}/${summary.taskTotal}',
              fraction: summary.taskTotal == 0
                  ? null
                  : summary.doneTasks.length / summary.taskTotal,
            ),
            _MetricRow(
              label: l10n.navNotes,
              value: '${summary.notesTouched.length}',
            ),
            _MetricRow(
              label: l10n.navGoals,
              value: '${summary.goalsUpdated.length}',
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value, this.fraction});

  final String label;
  final String value;
  final double? fraction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: theme.textTheme.bodyMedium),
          ),
          Expanded(
            child: fraction == null
                ? const SizedBox.shrink()
                : ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: fraction!.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: scheme.primary,
                    ),
                  ),
          ),
          SizedBox(
            width: 56,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.current,
    required this.previous,
    required this.week,
  });

  final DaySummary current;
  final DaySummary previous;
  final DaySummary week;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _CompareRow(
              label: l10n.historyVsYesterday,
              current: current.percent,
              other: previous.percent,
            ),
            const SizedBox(height: 12),
            _CompareRow(
              label: l10n.historyVsWeekAgo,
              current: current.percent,
              other: week.percent,
            ),
          ],
        ),
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.current,
    required this.other,
  });

  final String label;
  final int? current;
  final int? other;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final noData = current == null || other == null;
    final diff = noData ? 0 : current! - other!;
    final IconData icon = diff > 0
        ? Icons.arrow_upward
        : diff < 0
        ? Icons.arrow_downward
        : Icons.remove;
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
        Text(
          noData ? '—' : '$other% → $current%',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!noData) Icon(icon, size: 16, color: scheme.primary),
              Text(
                noData ? '' : (diff > 0 ? '+$diff' : '$diff'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.days,
    required this.selected,
    required this.onSelect,
  });

  final List<DaySummary> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.historyChartTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 16),
            SizedBox(
              height: 136,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in days)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(day.day),
                        child: _ChartBar(
                          summary: day,
                          selected: day.day == selected,
                          scheme: scheme,
                          labelStyle: theme.textTheme.labelSmall,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartBar extends StatelessWidget {
  const _ChartBar({
    required this.summary,
    required this.selected,
    required this.scheme,
    required this.labelStyle,
  });

  final DaySummary summary;
  final bool selected;
  final ColorScheme scheme;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final percent = summary.percent;
    final height = percent == null ? 4.0 : 6 + 100 * percent / 100;
    final color = percent == null
        ? scheme.outlineVariant
        : selected
        ? scheme.primary
        : scheme.primary.withValues(alpha: 0.45);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${summary.day.day}',
            style: labelStyle?.copyWith(
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Итоги недели: процент выполнения, лучший день и динамика к прошлой неделе.
class _WeeklyReviewCard extends StatelessWidget {
  const _WeeklyReviewCard({required this.review});

  final WeeklyReview review;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final percent = review.percent;
    final delta = review.delta;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.reviewTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            if (percent == null)
              Text(l10n.reviewNoData, style: theme.textTheme.bodyMedium)
            else ...[
              Row(
                children: [
                  Text(
                    '$percent%',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.reviewSentence(
                        review.habitsDone,
                        review.habitsDue,
                        review.tasksDone,
                      ),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.reviewBestDay,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    review.bestDay == null
                        ? '—'
                        : '${DateFormat.MMMEd(locale).format(review.bestDay!)} · ${review.bestDayPercent}%',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.historyVsWeekAgo,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  if (delta == null)
                    Text(
                      l10n.reviewNoPrev,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  else ...[
                    Icon(
                      delta > 0
                          ? Icons.arrow_upward
                          : delta < 0
                          ? Icons.arrow_downward
                          : Icons.remove,
                      size: 16,
                      color: delta > 0
                          ? scheme.primary
                          : delta < 0
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                    ),
                    Text(
                      delta > 0 ? '+$delta%' : '$delta%',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Умные инсайты: простые закономерности по чек-инам (сон/привычки против
/// настроения/энергии). Пока данных мало — честная заглушка.
class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.records});

  final List<DayRecord> records;

  static const _minSamples = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final insights = buildInsights(records, minSamples: _minSamples);
    final samples = insightSampleCount(records);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.insightsTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            if (insights.isEmpty)
              Text(
                samples < _minSamples
                    ? l10n.insightsNotEnough(samples, _minSamples)
                    : l10n.insightsNone,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              for (final insight in insights)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        insight.positive
                            ? Icons.trending_up
                            : Icons.trending_down,
                        size: 18,
                        color: insight.positive
                            ? theme.colorScheme.primary
                            : theme.colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _insightText(l10n, insight),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  String _insightText(AppLocalizations l10n, HabitInsight insight) {
    final diff = insight.diff.abs().toStringAsFixed(1);
    return switch (insight.kind) {
      InsightKind.sleepMood => insight.positive
          ? l10n.insightSleepMoodUp(diff)
          : l10n.insightSleepMoodDown(diff),
      InsightKind.sleepEnergy => insight.positive
          ? l10n.insightSleepEnergyUp(diff)
          : l10n.insightSleepEnergyDown(diff),
      InsightKind.habitsMood => insight.positive
          ? l10n.insightHabitsMoodUp(diff)
          : l10n.insightHabitsMoodDown(diff),
      InsightKind.habitsEnergy => insight.positive
          ? l10n.insightHabitsEnergyUp(diff)
          : l10n.insightHabitsEnergyDown(diff),
    };
  }
}

/// Годовая сетка активности в стиле GitHub: 53 недели, интенсивность
/// цвета — процент выполнения дня; тултип по наведению, тап выбирает день.
class _YearHeatmapCard extends StatelessWidget {
  const _YearHeatmapCard({
    required this.today,
    required this.selected,
    required this.summaryFor,
    required this.onSelect,
  });

  final DateTime today;
  final DateTime selected;
  final DaySummary Function(DateTime day) summaryFor;
  final ValueChanged<DateTime> onSelect;

  static const _weeks = 53;
  static const _size = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final firstDay = addDays(startOfWeek(today), -(_weeks - 1) * 7);

    // Суммаризацию кэшируем на один билд: 53 недели × 7 дней.
    final summaryCache = <String, DaySummary>{};
    DaySummary summaryOf(DateTime day) => summaryCache.putIfAbsent(
      dayKey(day),
      () => summaryFor(day),
    );

    final levelColors = [
      scheme.surfaceContainerHighest,
      scheme.primary.withValues(alpha: 0.25),
      scheme.primary.withValues(alpha: 0.45),
      scheme.primary.withValues(alpha: 0.7),
      scheme.primary,
    ];

    Widget cell(DateTime date) {
      final inFuture = date.isAfter(today);
      final summary = inFuture ? null : summaryOf(date);
      final level = activityLevel(summary?.percent);
      final tooltip = inFuture || summary == null
          ? dayKey(date)
          : '${dayKey(date)} · ${summary.percent ?? '—'}%';
      return Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: inFuture ? null : () => onSelect(date),
          child: Container(
            width: _size,
            height: _size,
            margin: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              color: inFuture
                  ? Colors.transparent
                  : levelColors[level],
              borderRadius: BorderRadius.circular(3),
              border: date == selected
                  ? Border.all(color: scheme.primary, width: 2)
                  : date == today
                  ? Border.all(color: scheme.outline)
                  : null,
            ),
          ),
        ),
      );
    }

    // Метки месяцев над колонками недель, где месяц меняется.
    final monthLabels = <Widget>[SizedBox(width: 30)];
    var lastMonth = -1;
    for (var week = 0; week < _weeks; week++) {
      final date = addDays(firstDay, week * 7);
      if (date.month != lastMonth) {
        lastMonth = date.month;
        monthLabels.add(
          SizedBox(
            width: _size + 3,
            child: Text(
              DateFormat.MMM(locale).format(date),
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.visible,
            ),
          ),
        );
      } else {
        monthLabels.add(SizedBox(width: _size + 3));
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.heatmapYearTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: monthLabels),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text(
                          DateFormat.E(locale).format(firstDay),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      for (var week = 0; week < _weeks; week++)
                        Column(
                          children: [
                            for (var day = 0; day < 7; day++)
                              cell(addDays(firstDay, week * 7 + day)),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
