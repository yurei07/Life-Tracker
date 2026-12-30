import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/goals/presentation/goal_card.dart';
import 'package:life_tracker/features/goals/presentation/goal_form.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/empty_with_cta.dart';

const _goalFolders = ['year', 'month', 'dream'];
const _archiveFolder = 'archive';

class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  String? _selectedFolder;
  late String _query = widget.initialQuery;
  late final TextEditingController _search = TextEditingController(text: _query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
                    goal.description.toLowerCase().contains(query) ||
                    goal.category.toLowerCase().contains(query),
              )
              .toList();
    // Завершённые цели уходят в «Архив» и не мешают активным.
    final archive = _selectedFolder == _archiveFolder;
    final List<Goal> visible;
    if (archive) {
      visible = searched.where(goalCompleted).toList();
    } else if (_selectedFolder == null) {
      visible = searched.where((goal) => !goalCompleted(goal)).toList();
    } else {
      visible = searched
          .where(
            (goal) =>
                goalCategory(goal) == _selectedFolder && !goalCompleted(goal),
          )
          .toList();
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navGoals)),
      floatingActionButton: goals.isEmpty
          ? null
          : FloatingActionButton.extended(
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
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: l10n.goalsSearchHint,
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
                      ? EmptyWithCta(
                          icon: Icons.flag_outlined,
                          text: l10n.goalsEmpty,
                          actionLabel: l10n.goalNewTitle,
                          onAction: () => showGoalForm(context),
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
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              avatar: Icon(
                Icons.archive_outlined,
                size: 17,
                color: selected == _archiveFolder
                    ? scheme.surface
                    : scheme.onSurfaceVariant,
              ),
              label: Text(l10n.goalArchive),
              selected: selected == _archiveFolder,
              onSelected: (_) => onChanged(_archiveFolder),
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
        children.add(GoalCard(goal: goal));
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
      children: children,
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
