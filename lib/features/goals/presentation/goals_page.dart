import 'package:life_tracker/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/goals/presentation/goal_form.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/document/document_block.dart';

class GoalsPage extends ConsumerWidget {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsStreamProvider);
    final goals = [...?goalsAsync.value]
      ..sort(
        (a, b) =>
            goalFolderRank(a.category).compareTo(goalFolderRank(b.category)),
      );

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.navGoals)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showGoalForm(context),
        icon: const Icon(Icons.flag),
        label: Text(context.l10n.goalNewTitle),
      ),
      body: goalsAsync.isLoading && goals.isEmpty
          ? loadingOrError(goalsAsync.error)
          : goals.isEmpty
          ? Center(child: Text(context.l10n.goalsEmpty))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: goals.length,
              itemBuilder: (context, index) {
                final goal = goals[index];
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
                          children: [
                            CircleAvatar(
                              backgroundColor: Color(goal.color)
                                  .withValues(alpha: 0.25),
                              child: Icon(
                                goalIconData(goal.icon),
                                color: Color(goal.color),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${goalFolderName(context, goal.category)} · ${goal.title}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  if (goal.description.isNotEmpty)
                                    Text(
                                      goal.description,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  showGoalForm(context, goal: goal);
                                } else if (value == 'delete') {
                                  ref
                                      .read(goalRepositoryProvider)
                                      .deleteGoal(goal.id);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text(context.l10n.actionEdit),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(context.l10n.delete),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (goal.blocksJson != null) ...[
                          const SizedBox(height: 12),
                          DocumentView(
                            blocks: decodeDocumentBlocks(goal.blocksJson),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: percent,
                                  minHeight: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${(percent * 100).round()}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${numberFormat.format(goal.progress)} / '
                          '${numberFormat.format(goal.target)} ${goal.unit}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () => ref
                                  .read(goalRepositoryProvider)
                                  .updateProgress(
                                    goal.id,
                                    goal.progress - progressStep,
                                  ),
                              icon: const Icon(Icons.remove),
                              label: Text(
                                '-${numberFormat.format(progressStep)}',
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => ref
                                  .read(goalRepositoryProvider)
                                  .updateProgress(
                                    goal.id,
                                    goal.progress + progressStep,
                                  ),
                              icon: const Icon(Icons.add),
                              label: Text(
                                '+${numberFormat.format(progressStep)}',
                              ),
                            ),
                            const Spacer(),
                            if (goal.dueDay != null)
                              Text(
                                DateFormat.MMMd(
                                  Localizations.localeOf(context)
                                      .toLanguageTag(),
                                ).format(parseDayKey(goal.dueDay!)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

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
