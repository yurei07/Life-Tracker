import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/goals/presentation/goal_form.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:life_tracker/shared/undo_delete.dart';

const _goalFolders = ['year', 'month', 'dream'];

class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  String? _selectedFolder;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final goalsAsync = ref.watch(goalsStreamProvider);
    final goals = [...?goalsAsync.value]
      ..sort((a, b) {
        final byFolder = goalFolderRank(a.category)
            .compareTo(goalFolderRank(b.category));
        if (byFolder != 0) return byFolder;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    final query = _query.toLowerCase().trim();
    final searched = query.isEmpty
        ? goals
        : goals
              .where(
                (goal) =>
                    goal.title.toLowerCase().contains(query) ||
                    goal.category.toLowerCase().contains(query),
              )
              .toList();
    final visible = _selectedFolder == null
        ? searched
        : searched
              .where((goal) => goalCategory(goal) == _selectedFolder)
              .toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navGoals)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showGoalForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.goalNewTitle),
      ),
      body: goalsAsync.isLoading && goals.isEmpty
          ? loadingOrError(goalsAsync.error)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: l10n.homeSearchHint,
                      prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (goals.isNotEmpty)
                  _GoalFolderFilter(
                    selected: _selectedFolder,
                    onChanged: (folder) =>
                        setState(() => _selectedFolder = folder),
                  ),
                Expanded(
                  child: goals.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              l10n.goalsEmpty,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : visible.isEmpty
                      ? Center(child: Text(l10n.goalsFolderEmpty))
                      : _GoalsList(
                          goals: visible,
                          showSections: _selectedFolder == null,
                        ),
                ),
              ],
            ),
    );
  }
}

class _GoalFolderFilter extends StatelessWidget {
  const _GoalFolderFilter({required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(l10n.filterAll),
              selected: selected == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
          for (final folder in _goalFolders)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(
                  goalFolderIcon(folder),
                  size: 17,
                  color: selected == folder
                      ? scheme.surface
                      : scheme.onSurfaceVariant,
                ),
                label: Text(goalFolderName(context, folder)),
                selected: selected == folder,
                onSelected: (_) => onChanged(folder),
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalsList extends StatelessWidget {
  const _GoalsList({required this.goals, required this.showSections});

  final List<Goal> goals;
  final bool showSections;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final folder in _goalFolders) {
      final items = goals
          .where((goal) => goalCategory(goal) == folder)
          .toList();
      if (items.isEmpty) continue;
      if (showSections) {
        children.add(
          Padding(
            padding: EdgeInsets.fromLTRB(4, children.isEmpty ? 4 : 20, 4, 10),
            child: Row(
              children: [
                Icon(goalFolderIcon(folder), size: 18),
                const SizedBox(width: 8),
                Text(
                  goalFolderName(context, folder).toUpperCase(),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${items.length}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        );
      }
      for (final goal in items) {
        children.add(_GoalCard(goal: goal));
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
      children: children,
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final percent = goal.target <= 0
        ? 0.0
        : (goal.progress / goal.target).clamp(0.0, 1.0);
    final progressStep = goal.unit.trim() == '%' ? 5.0 : 1.0;
    final numberFormat = NumberFormat(
      '0.##',
      Localizations.localeOf(context).toLanguageTag(),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Icon(
                    goalIconData(goal.icon),
                    size: 21,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.title, style: theme.textTheme.titleMedium),
                      if (goal.description.isNotEmpty)
                        Text(
                          goal.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: l10n.actionEdit,
                  onSelected: (value) {
                    if (value == 'edit') {
                      showGoalForm(context, goal: goal);
                    } else if (value == 'delete') {
                      deleteWithUndo(
                        context,
                        message: l10n.goalDeleted,
                        delete: () =>
                            ref.read(goalRepositoryProvider).deleteGoal(goal.id),
                        undo: () =>
                            ref.read(goalRepositoryProvider).restoreGoal(goal.id),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'edit', child: Text(l10n.actionEdit)),
                    PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                  ],
                ),
              ],
            ),
            if (goal.blocksJson != null) ...[
              const SizedBox(height: 12),
              DocumentView(blocks: decodeDocumentBlocks(goal.blocksJson)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: percent,
                      minHeight: 4,
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${(percent * 100).round()}%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${numberFormat.format(goal.progress)} / '
                  '${numberFormat.format(goal.target)} ${goal.unit}',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                if (goal.dueDay != null)
                  Text(
                    DateFormat.MMMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).format(parseDayKey(goal.dueDay!)),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.actionDecrease,
                  onPressed: () => ref
                      .read(goalRepositoryProvider)
                      .updateProgress(goal.id, goal.progress - progressStep),
                  icon: const Icon(Icons.remove),
                ),
                Text(
                  '-${numberFormat.format(progressStep)}',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(width: 12),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.actionIncrease,
                  onPressed: () => ref
                      .read(goalRepositoryProvider)
                      .updateProgress(goal.id, goal.progress + progressStep),
                  icon: const Icon(Icons.add),
                ),
                Text(
                  '+${numberFormat.format(progressStep)}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String goalCategory(Goal goal) =>
    _goalFolders.contains(goal.category) ? goal.category : 'year';

int goalFolderRank(String category) => switch (category) {
  'month' => 1,
  'dream' => 2,
  _ => 0,
};

String goalFolderName(BuildContext context, String category) =>
    switch (category) {
      'month' => context.l10n.goalCategoryMonth,
      'dream' => context.l10n.goalCategoryDream,
      _ => context.l10n.goalCategoryYear,
    };

IconData goalFolderIcon(String category) => switch (category) {
  'month' => Icons.calendar_today_outlined,
  'dream' => Icons.auto_awesome_outlined,
  _ => Icons.calendar_view_month,
};
