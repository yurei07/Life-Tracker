import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/gamification_provider.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';
import 'package:life_tracker/features/graph/presentation/graph_page.dart';
import 'package:life_tracker/features/graph/presentation/graph_view.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/gamification/presentation/gamification_page.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/goals/presentation/goal_card.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_form_page.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/tasks/presentation/task_editor_page.dart';
import 'package:life_tracker/features/today/domain/day_progress.dart';
import 'package:life_tracker/features/today/domain/home_layout.dart';
import 'package:life_tracker/features/today/domain/quick_stats.dart';
import 'package:life_tracker/features/today/presentation/home_cards.dart';
import 'package:life_tracker/shared/info_hint.dart';

/// Номера вкладок HomeShell, на которые ведут кнопки «Все».
const homeHabitsTab = 1;
const homeTasksTab = 2;
const homeGoalsTab = 5;
const homeNotesTab = 6;

/// Данные главного экрана, собранные один раз на билд страницы.
class HomeData {
  const HomeData({
    required this.habits,
    required this.logs,
    required this.slots,
    required this.tasks,
    required this.subtasks,
    required this.notes,
    required this.goals,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<HabitSlot> slots;
  final List<Task> tasks;
  final List<TaskSubtask> subtasks;
  final List<Note> notes;
  final List<Goal> goals;
}

/// Контекст секций: поисковый запрос и навигация.
class HomeExtras {
  const HomeExtras({required this.query, this.onOpenTab, this.onOpenPalette});

  final String query;
  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenPalette;
}

String homeWidgetTitle(BuildContext context, HomeWidgetKind kind) =>
    switch (kind) {
      HomeWidgetKind.dayProgress => context.l10n.homeWidgetDayProgress,
      HomeWidgetKind.tasks => context.l10n.homeTasks,
      HomeWidgetKind.goals => context.l10n.homeMyGoals,
      HomeWidgetKind.habits => context.l10n.homeHabits,
      HomeWidgetKind.notes => context.l10n.homeNotes,
      HomeWidgetKind.activity => context.l10n.homeActivityTitle,
      HomeWidgetKind.stats => context.l10n.homeWidgetStats,
      HomeWidgetKind.graph => context.l10n.homeWidgetGraph,
    };

IconData homeWidgetIcon(HomeWidgetKind kind) => switch (kind) {
  HomeWidgetKind.dayProgress => Icons.data_usage_outlined,
  HomeWidgetKind.tasks => Icons.checklist,
  HomeWidgetKind.goals => Icons.flag,
  HomeWidgetKind.habits => Icons.repeat,
  HomeWidgetKind.notes => Icons.sticky_note_2_outlined,
  HomeWidgetKind.activity => Icons.insights,
  HomeWidgetKind.stats => Icons.query_stats_outlined,
  HomeWidgetKind.graph => Icons.account_tree_outlined,
};

/// Полный блок главного экрана: заголовок секции и содержимое.
Widget buildHomeSection(
  BuildContext context,
  WidgetRef ref,
  HomeWidgetKind kind,
  HomeData data,
  HomeExtras extras,
) => switch (kind) {
  HomeWidgetKind.dayProgress => _dayProgressSection(context, ref, data),
  HomeWidgetKind.tasks => _tasksSection(context, ref, data, extras),
  HomeWidgetKind.goals => _goalsSection(context, ref, data, extras),
  HomeWidgetKind.habits => _habitsSection(context, ref, data, extras),
  HomeWidgetKind.notes => _notesSection(context, ref, data, extras),
  HomeWidgetKind.activity => _activitySection(context, ref, data),
  HomeWidgetKind.stats => _statsSection(context, ref, data),
  HomeWidgetKind.graph => _graphSection(context, ref, data),
};

Widget _dayProgressSection(BuildContext context, WidgetRef ref, HomeData data) {
  final l10n = context.l10n;
  final today = ref.watch(todayProvider);
  final includeHabits = ref.watch(includeHabitsInDayProgressProvider);
  final gam = ref.watch(gamificationProvider).value;
  final progress = computeDayProgress(
    tasks: data.tasks,
    habits: data.habits,
    logs: data.logs,
    today: today,
    includeHabits: includeHabits,
  );
  return DayProgressCard(
    subtitle: progress.allDone ? l10n.homeAllDone : l10n.homeFocusHint,
    percent: progress.percent,
    tasksDone: progress.tasksDone,
    tasksTotal: progress.tasksTotal,
    habitsDone: progress.habitsDone,
    habitsTotal: progress.habitsTotal,
    showHabits: includeHabits,
    seasonText: gam == null
        ? null
        : gam.season.isRecovery
        ? l10n.homeRecoveryWeek
        : l10n.homeSeasonWeek(gam.season.number, gam.season.week),
  );
}

Widget _tasksSection(
  BuildContext context,
  WidgetRef ref,
  HomeData data,
  HomeExtras extras,
) {
  final l10n = context.l10n;
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final today = ref.watch(todayProvider);
  final day = dayKey(today);
  final focusLimit = ref.watch(focusLimitProvider);

  final todayTasks = data.tasks
      .where(
        (task) =>
            task.deletedAt == null &&
            (task.dueDay == null || task.dueDay == day),
      )
      .toList();
  final pendingTasks = todayTasks.where((task) => !task.done).toList();
  // Главный фокус (MIT): закреплённая задача, иначе первая срочная.
  Task? mainFocus;
  for (final task in pendingTasks) {
    if (task.pinned) {
      mainFocus = task;
      break;
    }
  }
  mainFocus ??= pendingTasks
      .where((task) => task.priority == 'high')
      .firstOrNull;
  final orderedTasks = mainFocus == null
      ? pendingTasks
      : [
          mainFocus,
          ...pendingTasks.where((task) => task.id != mainFocus!.id),
        ];
  final query = extras.query.toLowerCase().trim();
  final taskLimit = focusLimit <= 0 ? orderedTasks.length : focusLimit;
  final searchedTasks = query.isEmpty
      ? orderedTasks.take(taskLimit)
      : data.tasks
            .where(
              (t) =>
                  t.deletedAt == null &&
                  (t.title.toLowerCase().contains(query) ||
                      t.notes.toLowerCase().contains(query) ||
                      t.tags.toLowerCase().contains(query)),
            )
            .take(taskLimit);
  final searchedNotes = query.isEmpty
      ? const <Note>[]
      : data.notes
            .where(
              (note) =>
                  note.title.toLowerCase().contains(query) ||
                  note.body.toLowerCase().contains(query) ||
                  note.tags.toLowerCase().contains(query),
            )
            .take(6);
  final searchedHabits = query.isEmpty
      ? const <Habit>[]
      : data.habits
            .where(
              (habit) =>
                  habit.name.toLowerCase().contains(query) ||
                  habit.description.toLowerCase().contains(query),
            )
            .take(6);
  final searchedGoals = query.isEmpty
      ? const <Goal>[]
      : data.goals
            .where(
              (goal) =>
                  goal.title.toLowerCase().contains(query) ||
                  goal.description.toLowerCase().contains(query) ||
                  goal.category.toLowerCase().contains(query),
            )
            .take(6);
  final habitStats = <String, HabitStats>{
    for (final habit in data.habits)
      habit.id: computeStats(habit, data.logs, today),
  };

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HomeSectionHeader(
        title: l10n.homeTasks,
        icon: Icons.checklist,
        onOpen: extras.onOpenTab == null
            ? null
            : () => extras.onOpenTab!(homeTasksTab),
      ),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            if (searchedTasks.isEmpty &&
                searchedNotes.isEmpty &&
                searchedHabits.isEmpty &&
                searchedGoals.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.homeTasksEmpty)),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TaskEditorPage(),
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.tasksAdd),
                    ),
                  ],
                ),
              )
            else ...[
              for (final task in searchedTasks)
                HomeTaskTile(
                  key: ValueKey('home-task-${task.id}'),
                  task: task,
                  mainFocus: task.id == mainFocus?.id,
                  subtasks: data.subtasks
                      .where((subtask) => subtask.taskId == task.id)
                      .toList(),
                ),
              for (final note in searchedNotes)
                HomeSearchNoteTile(note: note),
              for (final habit in searchedHabits)
                HomeSearchHabitTile(habit: habit, stats: habitStats[habit.id]!),
              for (final goal in searchedGoals) HomeSearchGoalTile(goal: goal),
            ],
            if (query.isNotEmpty) HomeCreateTaskFromSearch(query: query),
            const Divider(height: 1),
            const HomeQuickAddTask(),
          ],
        ),
      ),
    ],
  );
}

Widget _goalsSection(
  BuildContext context,
  WidgetRef ref,
  HomeData data,
  HomeExtras extras,
) {
  final l10n = context.l10n;
  final wide = MediaQuery.sizeOf(context).width >= 960;
  final active = [
    for (final goal in data.goals) if (!goalCompleted(goal)) goal,
  ];
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HomeSectionHeader(
        title: l10n.homeMyGoals,
        icon: Icons.flag,
        onOpen: extras.onOpenTab == null
            ? null
            : () => extras.onOpenTab!(homeGoalsTab),
      ),
      const SizedBox(height: 8),
      if (active.isEmpty)
        HomeEmptyCard(
          text: l10n.goalsEmpty,
          icon: Icons.flag_outlined,
          action: l10n.goalNewTitle,
          onAction: extras.onOpenTab == null
              ? null
              : () => extras.onOpenTab!(homeGoalsTab),
        )
      else if (wide)
        Column(
          children: [
            for (final goal in active.take(4)) GoalCompactRow(goal: goal),
          ],
        )
      else
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: active.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) => SizedBox(
              width: 264,
              child: GoalCard(goal: active[index], compact: true),
            ),
          ),
        ),
    ],
  );
}

Widget _habitsSection(
  BuildContext context,
  WidgetRef ref,
  HomeData data,
  HomeExtras extras,
) {
  final l10n = context.l10n;
  final today = ref.watch(todayProvider);
  final day = dayKey(today);
  final dueHabits = data.habits
      .where((habit) => isDueOn(habit, today))
      .toList();

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HomeSectionHeader(
        title: l10n.homeHabits,
        icon: Icons.repeat,
        onOpen: extras.onOpenTab == null
            ? null
            : () => extras.onOpenTab!(homeHabitsTab),
      ),
      const SizedBox(height: 8),
      if (dueHabits.isEmpty)
        HomeEmptyCard(
          text: l10n.homeHabitsEmpty,
          icon: Icons.repeat,
          action: l10n.todayAddHabit,
          onAction: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const HabitFormPage())),
        )
      else
        for (final habit in dueHabits)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: HomeHabitTile(
              habit: habit,
              log: logFor(data.logs, habit.id, day),
              day: day,
              slots: data.slots,
              stats: computeStats(habit, data.logs, today),
            ),
          ),
    ],
  );
}

Widget _notesSection(
  BuildContext context,
  WidgetRef ref,
  HomeData data,
  HomeExtras extras,
) {
  final l10n = context.l10n;
  final wide = MediaQuery.sizeOf(context).width >= 960;
  final recentNotes = data.notes.take(wide ? 3 : 4).toList();

  void openNote() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const NoteEditorPage()));
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HomeSectionHeader(
        title: l10n.homeNotes,
        icon: Icons.sticky_note_2_outlined,
        onOpen: extras.onOpenTab == null
            ? null
            : () => extras.onOpenTab!(homeNotesTab),
        trailing: wide
            ? IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.noteNewTitle,
                onPressed: openNote,
                icon: const Icon(Icons.edit_outlined, size: 18),
              )
            : null,
      ),
      const SizedBox(height: 8),
      if (recentNotes.isEmpty)
        HomeEmptyCard(
          text: l10n.homeNotesEmpty,
          icon: Icons.sticky_note_2_outlined,
          action: l10n.noteNewTitle,
          onAction: openNote,
        )
      else if (wide)
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final note in recentNotes) NoteListRow(note: note),
            ],
          ),
        )
      else
        SizedBox(
          height: 158,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recentNotes.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              if (index == recentNotes.length) {
                return HomeAddNoteCard(onTap: openNote);
              }
              return NotePreviewCard(note: recentNotes[index]);
            },
          ),
        ),
    ],
  );
}

Widget _activitySection(BuildContext context, WidgetRef ref, HomeData data) {
  final l10n = context.l10n;
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final compact = MediaQuery.sizeOf(context).width >= 960;
  return Card(
    margin: EdgeInsets.zero,
    child: SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.insights, color: scheme.primary, size: compact ? 18 : 24),
                SizedBox(width: compact ? 8 : 12),
                Expanded(
                  child: Text(
                    l10n.homeActivityTitle,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InfoHintButton(
                  title: l10n.homeActivityHintTitle,
                  lines: [
                    l10n.homeActivityHintHabits,
                    l10n.homeActivityHintTasks,
                    l10n.homeActivityHintColor,
                    l10n.homeActivityHintRest,
                  ],
                ),
              ],
            ),
            SizedBox(height: compact ? 10 : 14),
            ActivityHeatmap(
              habits: data.habits,
              logs: data.logs,
              tasks: data.tasks,
              showLabels: compact,
            ),
            if (!compact) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final entry in [
                    (0, l10n.activityLevel0),
                    (1, l10n.activityLevel1),
                    (2, l10n.activityLevel2),
                    (3, l10n.activityLevel3),
                    (4, l10n.activityLevel4),
                  ])
                    ActivityLegendDot(
                      color: _legendColor(scheme, entry.$1),
                      label: entry.$2,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

Color _legendColor(ColorScheme scheme, int count) {
  if (count <= 0) return scheme.surfaceContainerHighest;
  final opacity = switch (count) {
    1 => 0.25,
    2 => 0.45,
    3 => 0.65,
    _ => 0.9,
  };
  return Color.alphaBlend(
    scheme.primary.withValues(alpha: opacity),
    scheme.surface,
  );
}

Widget _statsSection(BuildContext context, WidgetRef ref, HomeData data) {
  final l10n = context.l10n;
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final today = ref.watch(todayProvider);
  final stats = computeQuickStats(
    today: today,
    habits: data.habits,
    logs: data.logs,
    tasks: data.tasks,
    goals: data.goals,
    shiftMinutes: ref.watch(dayEndShiftProvider),
  );

  return Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.query_stats_outlined, color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.homeWidgetStats,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              InfoHintButton(
                title: l10n.statsLevelHintTitle,
                lines: [l10n.statsLevelHint],
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.gamStatsOpen,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GamificationPage()),
                ),
                icon: const Icon(Icons.military_tech_outlined),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!stats.hasData)
            Text(
              l10n.statsNoData,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: l10n.statsWeek,
                    value: stats.weekPercent == null
                        ? '—'
                        : '${stats.weekPercent}%',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatTile(
                    label: l10n.statsBestStreak,
                    value: l10n.streakDays(stats.bestStreak),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatTile(
                    label: l10n.statsActiveDays,
                    value: '${stats.activeDays28} / 28',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: l10n.statsGoalsAvg,
                    value: stats.goalsPercent == null
                        ? '—'
                        : '${stats.goalsPercent}%',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _LevelTile(state: ref.watch(gamificationProvider).value),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.state});

  final GamificationState? state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = this.state;
    return InkWell(
      onTap: state == null
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GamificationPage()),
            ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.military_tech_outlined,
                  size: 16,
                  color: state == null ? scheme.onSurfaceVariant : scheme.primary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    state == null
                        ? l10n.statsLevel
                        : '${l10n.gamLevelLabel(state.level)} · ${state.xp} XP',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (state != null && state.shields > 0) ...[
                  Icon(
                    Icons.shield_outlined,
                    size: 13,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 2),
                  Text('${state.shields}', style: theme.textTheme.labelSmall),
                ],
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: state == null || state.xpForNextLevel == 0
                    ? 0
                    : (state.xpIntoLevel / state.xpForNextLevel).clamp(0.0, 1.0),
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _graphSection(BuildContext context, WidgetRef ref, HomeData data) {
  final l10n = context.l10n;
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final graph = buildRelationsGraph(
    goals: data.goals,
    tasks: data.tasks,
    habits: data.habits,
    notes: data.notes,
  );
  final hasRelations = graph.nodes.isNotEmpty;

  return Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_tree_outlined, color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.homeWidgetGraph,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.graphExpand,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GraphPage()),
                ),
                icon: const Icon(Icons.open_in_full),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasRelations)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 220,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GraphPage()),
                  ),
                  child: Container(
                    color: const Color(0xFF0A0A0A),
                    padding: const EdgeInsets.all(6),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: 380,
                        height: 230,
                        child: GraphView(
                          graph: graph,
                          interactive: false,
                          compact: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
                color: const Color(0xFF0A0A0A),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                l10n.graphEmpty,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
