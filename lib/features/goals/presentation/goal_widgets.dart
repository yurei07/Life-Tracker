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
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/shared/document/document_block.dart';

/// Кольцо прогресса цели с процентом внутри.
class GoalProgressRing extends StatelessWidget {
  const GoalProgressRing({
    super.key,
    required this.percent,
    this.size = 56,
    this.strokeWidth = 5,
  });

  final int percent;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            strokeWidth: strokeWidth,
            strokeCap: StrokeCap.round,
          ),
          SizedBox(
            width: size - strokeWidth * 2 - 4,
            height: size - strokeWidth * 2 - 4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$percent%',
                maxLines: 1,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Галочка выполнения цели — прямо в карточке, без открытия формы.
class GoalDoneCheckbox extends ConsumerWidget {
  const GoalDoneCheckbox({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final completed = goalCompleted(goal);
    return Tooltip(
      message: completed ? l10n.goalMarkNotDone : l10n.goalMarkDone,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(goalRepositoryProvider).setCompleted(goal.id, !completed);
        },
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            completed ? Icons.check_circle : Icons.circle_outlined,
            size: 26,
            color: completed ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Задачи, привязанные к цели: отмечаются прямо здесь.
class GoalLinkedTasks extends ConsumerWidget {
  const GoalLinkedTasks({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tasks = ref
            .watch(tasksStreamProvider)
            .value
            ?.where((task) => task.deletedAt == null && task.goalId == goalId)
            .toList() ??
        const <Task>[];
    if (tasks.isEmpty) return const SizedBox.shrink();

    final repo = ref.read(taskRepositoryProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link, size: 15, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                context.l10n.goalLinkedTasks(tasks.length),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          for (final task in tasks)
            InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                repo.setDone(task.id, !task.done);
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      task.done
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: task.done
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.done ? scheme.onSurfaceVariant : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Кнопки изменения прогресса цели: тап-зона 48px, вибрация и состояние
/// «цель достигнута», чтобы +5 не выглядел как сломанная кнопка.
class GoalProgressControls extends ConsumerWidget {
  const GoalProgressControls({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final repo = ref.read(goalRepositoryProvider);
    final step = goalStep(goal);
    final stepLabel = step == step.roundToDouble()
        ? step.toStringAsFixed(0)
        : step.toString();
    final reached = goalCompleted(goal);

    void change(double delta) {
      HapticFeedback.selectionClick();
      repo.updateProgress(goal.id, goal.progress + delta);
    }

    return Row(
      children: [
        _GoalStepButton(
          tooltip: l10n.actionDecrease,
          icon: Icons.remove,
          label: '-$stepLabel',
          onTap: goal.progress <= 0 ? null : () => change(-step),
        ),
        const Spacer(),
        if (reached)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events, size: 16, color: scheme.primary),
              const SizedBox(width: 4),
              Text(
                l10n.goalReached,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        _GoalStepButton(
          tooltip: l10n.actionIncrease,
          icon: Icons.add,
          label: '+$stepLabel',
          onTap: reached ? null : () => change(step),
        ),
      ],
    );
  }
}

class _GoalStepButton extends StatelessWidget {
  const _GoalStepButton({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 56,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: enabled
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.4,
                      ),
              ),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: enabled
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.4,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Вертикальная шкала этапов: узлы с быстрыми чекбоксами, статусы и даты.
class MilestoneTimeline extends ConsumerWidget {
  const MilestoneTimeline({
    super.key,
    required this.goal,
    required this.milestones,
  });

  final Goal goal;
  final List<DocumentBlock> milestones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final repo = ref.read(goalRepositoryProvider);
    final today = ref.watch(todayProvider);

    if (milestones.isEmpty) {
      return Text(
        l10n.goalNoMilestones,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < milestones.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 34,
                  child: Column(
                    children: [
                      if (i > 0)
                        Expanded(
                          child: _TimelineLine(active: milestones[i - 1].checked),
                        ),
                      _TimelineNode(
                        checked: milestones[i].checked,
                        status: milestoneStatus(milestones[i], today),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          repo.setMilestoneDone(
                            goal.id,
                            milestones[i].id,
                            !milestones[i].checked,
                          );
                        },
                      ),
                      if (i < milestones.length - 1)
                        Expanded(
                          child: _TimelineLine(active: milestones[i].checked),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 10,
                      bottom: i == milestones.length - 1 ? 0 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          milestones[i].text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            decoration: milestones[i].checked
                                ? TextDecoration.lineThrough
                                : null,
                            color: milestones[i].checked
                                ? scheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            _StatusChip(
                              status: milestoneStatus(milestones[i], today),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: _MilestoneDateButton(
                                date: milestones[i].dueDay,
                                onPick: () =>
                                    _pickDate(context, ref, milestones[i].id),
                                onClear: () => repo.setMilestoneDate(
                                  goal.id,
                                  milestones[i].id,
                                  null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    String blockId,
  ) async {
    final l10n = context.l10n;
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: l10n.goalMilestoneDate,
    );
    if (picked == null || !context.mounted) return;
    await ref
        .read(goalRepositoryProvider)
        .setMilestoneDate(goal.id, blockId, dayKey(picked));
  }
}

class _TimelineLine extends StatelessWidget {
  const _TimelineLine({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 2,
      color: active
          ? scheme.primary.withValues(alpha: 0.55)
          : scheme.outlineVariant.withValues(alpha: 0.6),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.checked,
    required this.status,
    required this.onTap,
  });

  final bool checked;
  final MilestoneStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: checked
              ? scheme.primary
              : status == MilestoneStatus.overdue
              ? scheme.error.withValues(alpha: 0.1)
              : Colors.transparent,
          border: Border.all(
            color: checked
                ? scheme.primary
                : status == MilestoneStatus.overdue
                ? scheme.error
                : scheme.outlineVariant,
            width: 2,
          ),
        ),
        child: checked
            ? Icon(Icons.check, size: 13, color: scheme.onPrimary)
            : null,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final MilestoneStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final (text, color, background) = switch (status) {
      MilestoneStatus.done => (l10n.legendDone, scheme.primary, scheme.primary),
      MilestoneStatus.overdue => (
        l10n.goalMilestoneOverdue,
        scheme.error,
        scheme.error,
      ),
      MilestoneStatus.dueToday => (
        l10n.goalMilestoneDueToday,
        scheme.primary,
        scheme.primary,
      ),
      MilestoneStatus.pending => (
        l10n.goalMilestonePending,
        scheme.onSurfaceVariant,
        scheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MilestoneDateButton extends StatelessWidget {
  const _MilestoneDateButton({
    required this.date,
    required this.onPick,
    required this.onClear,
  });

  final String? date;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = date == null
        ? l10n.goalMilestoneDate
        : DateFormat.MMMd(locale).format(parseDayKey(date!));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPick,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 13,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (date != null)
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onClear,
            child: Tooltip(
              message: l10n.goalMilestoneClearDate,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(
                  Icons.close,
                  size: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
