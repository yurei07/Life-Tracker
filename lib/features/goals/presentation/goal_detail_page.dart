import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/goals/presentation/goal_form.dart';
import 'package:life_tracker/features/goals/presentation/goal_widgets.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/undo_delete.dart';

/// Страница цели: прогресс, шкала этапов с быстрыми чекбоксами
/// и датами, план и связанные задачи.
class GoalDetailPage extends ConsumerWidget {
  const GoalDetailPage({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final goal = ref
        .watch(goalsStreamProvider)
        .value
        ?.where((goal) => goal.id == goalId)
        .firstOrNull;

    if (goal == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.navGoals)),
        body: Center(child: Text(l10n.goalDeletedOpen)),
      );
    }

    final percent = goalPercent(goal);
    final completed = goalCompleted(goal);
    final milestones = goalMilestones(goal);
    final notes = goalPlanNotes(goal);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          goal.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        actions: [
          IconButton(
            tooltip: l10n.actionEdit,
            onPressed: () => showGoalForm(context, goal: goal),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: l10n.delete,
            onPressed: () async {
              final navigator = Navigator.of(context);
              await deleteWithUndo(
                context,
                message: l10n.goalDeleted,
                delete: () =>
                    ref.read(goalRepositoryProvider).deleteGoal(goal.id),
                undo: () =>
                    ref.read(goalRepositoryProvider).restoreGoal(goal.id),
              );
              navigator.pop();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GoalDoneCheckbox(goal: goal),
                      const SizedBox(width: 8),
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
                            Text(
                              goal.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (goal.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                goal.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      GoalProgressRing(percent: percent, size: 72, strokeWidth: 6),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_formatAmount(goal.progress)} / '
                              '${_formatAmount(goal.target)} ${goal.unit}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: (percent / 100).clamp(0.0, 1.0),
                                minHeight: 6,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (completed)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.emoji_events,
                                        size: 15,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        l10n.goalReached,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: scheme.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  )
                                else if (milestones.isNotEmpty)
                                  Text(
                                    l10n.goalMilestonesProgress(
                                      milestones
                                          .where((block) => block.checked)
                                          .length,
                                      milestones.length,
                                    ),
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                const Spacer(),
                                if (goal.dueDay != null)
                                  Text(
                                    DateFormat.MMMd(
                                      Localizations.localeOf(
                                        context,
                                      ).toLanguageTag(),
                                    ).format(parseDayKey(goal.dueDay!)),
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!completed) ...[
                    const SizedBox(height: 8),
                    GoalProgressControls(goal: goal),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.checklist,
                        size: 20,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.goalMilestones,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MilestoneTimeline(goal: goal, milestones: milestones),
                ],
              ),
            ),
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.goalPlanTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DocumentView(blocks: notes),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GoalLinkedTasks(goalId: goal.id),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatAmount(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}
