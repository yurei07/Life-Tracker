import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/goals/presentation/goal_detail_page.dart';
import 'package:life_tracker/features/goals/presentation/goal_form.dart';
import 'package:life_tracker/features/goals/presentation/goal_widgets.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:life_tracker/shared/undo_delete.dart';

/// Карточка цели: галочка выполнения, кольцо прогресса с «X/Y»,
/// этапы с быстрыми чекбоксами и связанные задачи. Тап по карточке
/// открывает страницу цели.
class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.goal, this.compact = false});

  final Goal goal;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final percent = goalPercent(goal);
    final milestones = goalMilestones(goal);
    final numberFormat = NumberFormat('0.##', locale);

    final visibleMilestones = compact
        ? milestones.take(2).toList()
        : milestones;
    final hiddenMilestones = compact
        ? milestones.length - visibleMilestones.length
        : 0;

    return Card(
      margin: compact ? EdgeInsets.zero : const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GoalDetailPage(goalId: goal.id)),
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GoalDoneCheckbox(goal: goal),
                  const SizedBox(width: 8),
                  Container(
                    width: compact ? 34 : 42,
                    height: compact ? 34 : 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Icon(
                      goalIconData(goal.icon),
                      size: compact ? 17 : 21,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (goal.description.isNotEmpty && !compact) ...[
                          const SizedBox(height: 2),
                          Text(
                            goal.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!compact)
                    PopupMenuButton<String>(
                      tooltip: l10n.actionEdit,
                      onSelected: (value) {
                        if (value == 'edit') {
                          showGoalForm(context, goal: goal);
                        } else if (value == 'delete') {
                          deleteWithUndo(
                            context,
                            message: l10n.goalDeleted,
                            delete: () => ref
                                .read(goalRepositoryProvider)
                                .deleteGoal(goal.id),
                            undo: () => ref
                                .read(goalRepositoryProvider)
                                .restoreGoal(goal.id),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(l10n.actionEdit),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(l10n.delete),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  GoalProgressRing(
                    percent: percent,
                    size: compact ? 46 : 56,
                    strokeWidth: compact ? 4.5 : 5,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${numberFormat.format(goal.progress)} / '
                          '${numberFormat.format(goal.target)} ${goal.unit}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: (percent / 100).clamp(0.0, 1.0),
                            minHeight: 5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (milestones.isNotEmpty) ...[
                              Expanded(
                                child: Text(
                                  l10n.goalMilestonesProgress(
                                    milestones
                                        .where((block) => block.checked)
                                        .length,
                                    milestones.length,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                            if (goal.dueDay != null)
                              Text(
                                DateFormat.MMMd(locale).format(
                                  parseDayKey(goal.dueDay!),
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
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
              if (!compact) ...[
                const SizedBox(height: 8),
                GoalProgressControls(goal: goal),
              ],
              if (visibleMilestones.isNotEmpty) ...[
                const SizedBox(height: 6),
                _MilestoneChecklist(
                  goal: goal,
                  milestones: visibleMilestones,
                  hiddenCount: hiddenMilestones,
                ),
              ],
              if (!compact) GoalLinkedTasks(goalId: goal.id),
            ],
          ),
        ),
      ),
    );
  }
}

/// Компактная строка цели для главной: прогресс-полоса, процент,
/// срок и галочка выполнения прямо в строке.
class GoalCompactRow extends StatelessWidget {
  const GoalCompactRow({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final percent = goalPercent(goal);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GoalDetailPage(goalId: goal.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Icon(
                goalIconData(goal.icon),
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            goal.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$percent%',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (goal.dueDay != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Text(
                              DateFormat.MMM(locale).format(
                                parseDayKey(goal.dueDay!),
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (percent / 100).clamp(0.0, 1.0),
                        minHeight: 4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GoalDoneCheckbox(goal: goal),
            ],
          ),
        ),
      ),
    );
  }
}

/// Этапы цели прямо в карточке — с быстрыми чекбоксами.
class _MilestoneChecklist extends ConsumerWidget {
  const _MilestoneChecklist({
    required this.goal,
    required this.milestones,
    required this.hiddenCount,
  });

  final Goal goal;
  final List<DocumentBlock> milestones;
  final int hiddenCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final repo = ref.read(goalRepositoryProvider);
    final today = ref.watch(todayProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in milestones)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              HapticFeedback.selectionClick();
              repo.setMilestoneDone(goal.id, block.id, !block.checked);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    block.checked
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 17,
                    color: block.checked
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      block.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        decoration: block.checked
                            ? TextDecoration.lineThrough
                            : null,
                        color: block.checked
                            ? scheme.onSurfaceVariant
                            : null,
                      ),
                    ),
                  ),
                  if (block.dueDay != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      DateFormat.MMMd(
                        Localizations.localeOf(context).toLanguageTag(),
                      ).format(parseDayKey(block.dueDay!)),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: milestoneStatus(block, today) ==
                                MilestoneStatus.overdue
                            ? scheme.error
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (hiddenCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: 25, top: 2),
            child: Text(
              l10n.goalMilestonesMore(hiddenCount),
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
