import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/domain/goal_steps.dart';
import 'package:life_tracker/features/goals/presentation/goal_detail_page.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_detail_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/tasks/presentation/task_due.dart';
import 'package:life_tracker/features/tasks/presentation/task_subtasks.dart';
import 'package:life_tracker/features/today/domain/activity.dart';

/// Карточка «Прогресс дня»: кольцо с процентом, сводка и полоса дня.
class DayProgressCard extends StatelessWidget {
  const DayProgressCard({
    super.key,
    required this.subtitle,
    required this.percent,
    required this.tasksDone,
    required this.tasksTotal,
    required this.habitsDone,
    required this.habitsTotal,
    required this.showHabits,
    this.seasonText,
  });

  final String subtitle;
  final int percent;
  final int tasksDone;
  final int tasksTotal;
  final int habitsDone;
  final int habitsTotal;
  final bool showHabits;
  final String? seasonText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DotGridPainter(
                  color: scheme.onSurface.withValues(alpha: 0.16),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          HomeSummaryPill(
                            icon: Icons.checklist,
                            text: l10n.homeTasksSummary(tasksDone, tasksTotal),
                          ),
                          if (showHabits)
                            HomeSummaryPill(
                              icon: Icons.repeat,
                              text: l10n.homeHabitsSummary(
                                habitsDone,
                                habitsTotal,
                              ),
                            ),
                          if (seasonText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: scheme.primary.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      seasonText!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: (percent / 100).clamp(0.0, 1.0),
                          minHeight: 10,
                          backgroundColor: scheme.outline.withValues(
                            alpha: 0.45,
                          ),
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _ProgressRing(percent: percent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const spacing = 16.0;
    for (var x = 8.0; x < size.width; x += spacing) {
      for (var y = 8.0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class HomeSummaryPill extends StatelessWidget {
  const HomeSummaryPill({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.onSurface),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = (percent / 100).clamp(0.0, 1.0);

    return SizedBox(
      width: 92,
      height: 92,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: animated,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: scheme.primary,
                ),
              ),
              SizedBox(
                width: 70,
                height: 70,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$percent%',
                        maxLines: 1,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (percent >= 100)
                        Icon(Icons.check, size: 16, color: scheme.primary),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Заголовок секции главного экрана с кнопкой «Все».
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    required this.icon,
    this.onOpen,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onOpen;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
          if (onOpen != null)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: scheme.onSurfaceVariant,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                textStyle: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: onOpen,
              child: Text(context.l10n.homeViewAll),
            ),
        ],
      ),
    );
  }
}

class HomeEmptyCard extends StatelessWidget {
  const HomeEmptyCard({
    super.key,
    required this.text,
    required this.icon,
    required this.action,
    this.onAction,
  });

  final String text;
  final IconData icon;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 10),
      child: Row(
        children: [
          Icon(icon, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          Flexible(
            child: TextButton(
              onPressed: onAction,
              child: Text(action, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }
}

/// Плитка привычки на главном экране: описание, под-расписание,
/// чекбокс или счётчик.
class HomeHabitTile extends ConsumerWidget {
  const HomeHabitTile({
    super.key,
    required this.habit,
    required this.log,
    required this.day,
    required this.slots,
    required this.stats,
  });

  final Habit habit;
  final HabitLog? log;
  final String day;
  final List<HabitSlot> slots;
  final HabitStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final repo = ref.read(habitRepositoryProvider);
    final compact = ref.watch(compactCardsProvider);
    // Недельная привычка: галочка отражает закрытую недельную норму,
    // а не отметку конкретного дня.
    final completed = habit.scheduleKind == ScheduleKind.weekly
        ? stats.weekDone >= habit.timesPerWeek
        : isCompleted(habit, log);
    final currentLog = log;
    final value = (currentLog != null && currentLog.status == LogStatus.done)
        ? currentLog.value
        : 0.0;

    final String subtitle;
    if (isFrozen(log)) {
      subtitle = l10n.legendFrozen;
    } else if (habit.scheduleKind == ScheduleKind.weekly) {
      subtitle = l10n.weekProgress(stats.weekDone, habit.timesPerWeek);
    } else if (habit.kind == HabitKind.count) {
      subtitle =
          '${formatAmount(effectiveTarget(habit))} ${habit.unit} · '
                  '${scheduleSummary(context, habit)}'
              .trim();
    } else {
      subtitle = scheduleSummary(context, habit);
    }

    // Под-расписание: что запланировано на сегодня у этой привычки.
    final weekday = dayOf(parseDayKey(day)).weekday;
    final slot = slots
        .where((entry) => entry.habitId == habit.id && entry.weekday == weekday)
        .firstOrNull;
    final slotLabel = slot == null
        ? ''
        : [
            slot.time ?? '',
            slot.topic.trim(),
          ].where((part) => part.isNotEmpty).join(' · ');
    final streakTooltip = habit.scheduleKind == ScheduleKind.weekly
        ? l10n.streakWeeks(stats.currentStreak)
        : l10n.streakDays(stats.currentStreak);

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HabitDetailPage(habitId: habit.id)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, compact ? 6 : 8, 8, compact ? 6 : 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Color(habit.color).withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Icon(
                completed ? Icons.check : Icons.circle_outlined,
                size: 20,
                color: Color(habit.color),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: completed ? TextDecoration.lineThrough : null,
                      color: completed ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    slotLabel.isEmpty ? subtitle : '$subtitle · $slotLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            _HabitStreakBadge(
              count: stats.currentStreak,
              tooltip: streakTooltip,
            ),
            const SizedBox(width: 4),
            HabitDifficultyChip(habit: habit),
            const SizedBox(width: 2),
            habit.kind == HabitKind.check
                ? Checkbox(
                    value: completed,
                    shape: const CircleBorder(),
                    onChanged: (checked) {
                      HapticFeedback.selectionClick();
                      repo.setValue(habit.id, day, checked == true ? 1 : 0);
                    },
                  )
                : CountControl(
                    value: value,
                    onChanged: (next) {
                      HapticFeedback.selectionClick();
                      repo.setValue(habit.id, day, next);
                    },
                  ),
          ],
        ),
      ),
    );
  }
}

/// Компактный индикатор серии справа в плитке привычки.
class _HabitStreakBadge extends StatelessWidget {
  const _HabitStreakBadge({required this.count, required this.tooltip});

  final int count;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = count > 0;
    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 15,
            color: active
                ? scheme.primary
                : scheme.onSurfaceVariant.withValues(alpha: 0.55),
          ),
          const SizedBox(width: 2),
          Text(
            '$count',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: active ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Три точки сложности Мин/Норм/Макс: тап переключает действующую норму.
class HabitDifficultyChip extends ConsumerWidget {
  const HabitDifficultyChip({super.key, required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final current = habitDifficultyOf(habit);
    final label = switch (current) {
      HabitDifficulty.min => l10n.habitDifficultyMin,
      HabitDifficulty.norm => l10n.habitDifficultyNorm,
      HabitDifficulty.max => l10n.habitDifficultyMax,
    };
    return Tooltip(
      message:
          '${l10n.habitDifficultyLabel}: $label\n${l10n.habitDifficultyHint}',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          HapticFeedback.selectionClick();
          final next = HabitDifficulty
              .values[(current.index + 1) % HabitDifficulty.values.length];
          ref.read(habitRepositoryProvider).setDifficulty(habit.id, next);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 5,
                  height: 5,
                  margin: EdgeInsets.only(right: i == 2 ? 0 : 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= current.index
                        ? scheme.primary
                        : scheme.outlineVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Плитка задачи на главном экране с компактным списком подзадач.
class HomeTaskTile extends ConsumerWidget {
  const HomeTaskTile({
    super.key,
    required this.task,
    required this.subtasks,
    this.mainFocus = false,
  });

  final Task task;
  final List<TaskSubtask> subtasks;
  final bool mainFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final repo = ref.read(taskRepositoryProvider);
    final due = taskDueLabel(context, task, today: ref.watch(todayProvider));
    final priority = task.priority;
    final priorityLabel = switch (priority) {
      'high' => l10n.priorityHigh,
      'low' => l10n.priorityLow,
      _ => null,
    };
    final priorityColor = priority == 'high'
        ? scheme.error
        : scheme.onSurfaceVariant;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        repo.setDone(task.id, !task.done);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 10, 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Checkbox(
                value: task.done,
                shape: const CircleBorder(),
                onChanged: (value) {
                  HapticFeedback.selectionClick();
                  repo.setDone(task.id, value == true);
                },
              ),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (mainFocus && !task.done)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bolt, size: 14, color: scheme.primary),
                            const SizedBox(width: 3),
                            Text(
                              l10n.homeMainFocus,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: mainFocus && !task.done
                            ? FontWeight.w700
                            : null,
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.done ? scheme.onSurfaceVariant : null,
                      ),
                    ),
                    if (due != null)
                      Text(
                        due.text,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: due.overdue ? scheme.error : scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (subtasks.isNotEmpty)
                      TaskSubtaskList(
                        key: ValueKey('home-sub-${task.id}'),
                        subtasks: subtasks,
                        branch: true,
                        expandedByDefault:
                            mainFocus &&
                            MediaQuery.sizeOf(context).width >= 960,
                      ),
                  ],
                ),
              ),
            ),
            if (priorityLabel != null) ...[
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: priority == 'high'
                        ? scheme.error.withValues(alpha: 0.14)
                        : scheme.onSurfaceVariant.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: priority == 'high'
                          ? scheme.error.withValues(alpha: 0.55)
                          : scheme.outlineVariant,
                    ),
                  ),
                  child: Text(
                    priorityLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: priorityColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class HomeSearchNoteTile extends StatelessWidget {
  const HomeSearchNoteTile({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.sticky_note_2_outlined),
      title: Text(
        note.title.isEmpty ? context.l10n.noteWithoutTitle : note.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(note.body, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note))),
    );
  }
}

class HomeSearchHabitTile extends StatelessWidget {
  const HomeSearchHabitTile({
    super.key,
    required this.habit,
    required this.stats,
  });

  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    final subtitle = habit.scheduleKind == ScheduleKind.weekly
        ? context.l10n.weekProgress(stats.weekDone, habit.timesPerWeek)
        : context.l10n.streakDays(stats.currentStreak);
    return ListTile(
      leading: Icon(
        habit.kind == HabitKind.check
            ? Icons.check_circle_outline
            : Icons.numbers,
        color: Color(habit.color),
      ),
      title: Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HabitDetailPage(habitId: habit.id)),
      ),
    );
  }
}

class HomeSearchGoalTile extends StatelessWidget {
  const HomeSearchGoalTile({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final percent = goalPercent(goal);
    return ListTile(
      leading: const Icon(Icons.flag_outlined),
      title: Text(goal.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        goal.description.isEmpty
            ? '$percent%'
            : '$percent% · ${goal.description}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalDetailPage(goalId: goal.id)),
      ),
    );
  }
}

class HomeCreateTaskFromSearch extends ConsumerWidget {
  const HomeCreateTaskFromSearch({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.add_task),
      title: Text(
        context.l10n.homeCreateTask(query),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () => ref
          .read(taskRepositoryProvider)
          .addTask(query, dueDay: dayKey(ref.read(todayProvider))),
    );
  }
}

class HomeQuickAddTask extends ConsumerStatefulWidget {
  const HomeQuickAddTask({super.key});

  @override
  ConsumerState<HomeQuickAddTask> createState() => _HomeQuickAddTaskState();
}

class _HomeQuickAddTaskState extends ConsumerState<HomeQuickAddTask> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    await ref
        .read(taskRepositoryProvider)
        .addTask(title, dueDay: dayKey(ref.read(todayProvider)));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _add(),
      decoration: InputDecoration(
        hintText: context.l10n.homeQuickAdd,
        prefixIcon: const Icon(Icons.add),
        suffixIcon: IconButton(
          tooltip: context.l10n.save,
          onPressed: _add,
          icon: const Icon(Icons.arrow_upward),
        ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

class NotePreviewCard extends StatelessWidget {
  const NotePreviewCard({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final title = note.title.trim().isEmpty
        ? l10n.noteWithoutTitle
        : note.title;

    return SizedBox(
      width: 190,
      child: Material(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.photoId != null)
                NotePhoto(
                  photoId: note.photoId!,
                  width: double.infinity,
                  height: 82,
                  radius: 0,
                )
              else
                Container(
                  height: 4,
                  color: scheme.primary.withValues(alpha: 0.6),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (note.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        note.body.trim(),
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
            ],
          ),
        ),
      ),
    );
  }
}

class HomeAddNoteCard extends StatelessWidget {
  const HomeAddNoteCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 130,
      child: Material(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline, color: scheme.primary, size: 30),
              const SizedBox(height: 8),
              Text(
                context.l10n.noteNewTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _heatmapColor(ColorScheme scheme, int count) {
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

/// Карта активности за 12 недель. [showLabels] добавляет подписи
/// дней недели слева и месяцев снизу — компактный вид для главной ПК.
class ActivityHeatmap extends ConsumerWidget {
  const ActivityHeatmap({
    super.key,
    required this.habits,
    required this.logs,
    required this.tasks,
    this.showLabels = false,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<Task> tasks;
  final bool showLabels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = ref.watch(todayProvider);
    final shift = ref.watch(dayEndShiftProvider);
    final firstDay = activityGridStart(today);
    final logsByDay = <String, List<HabitLog>>{};
    for (final log in logs) {
      logsByDay.putIfAbsent(log.day, () => []).add(log);
    }
    final tasksByDay = completedTasksByDay(tasks, shiftMinutes: shift);

    final todayKey = dayKey(today);
    Widget cell(DateTime date) {
      final key = dayKey(date);
      return _HeatmapCell(
        date: date,
        activity: date.isAfter(today)
            ? null
            : computeDayActivity(
                day: date,
                habits: habits,
                logs: logsByDay[key] ?? const <HabitLog>[],
                tasksDone: tasksByDay[key] ?? 0,
              ),
        habits: habits,
        logs: logs,
        tasks: tasks,
        emptyColor: scheme.surfaceContainerHighest,
        isToday: key == todayKey,
      );
    }

    if (!showLabels) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var weekday = 0; weekday < 7; weekday++)
            Padding(
              padding: EdgeInsets.only(bottom: weekday == 6 ? 0 : 4),
              child: Row(
                children: [
                  for (var week = 0; week < activityWeeks; week++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: week == activityWeeks - 1 ? 0 : 4,
                        ),
                        child: cell(addDays(firstDay, week * 7 + weekday)),
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
    }

    const gutter = 26.0;
    const gap = 3.0;
    final monthWeeks = yearHeatmapMonthWeeks(firstDay, activityWeeks);
    final monday = DateTime(2026, 12, 7);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellByWidth =
            (constraints.maxWidth - gutter - gap * (activityWeeks - 1)) /
            activityWeeks;
        final maxHeight = constraints.maxHeight;
        final cellByHeight = maxHeight.isFinite
            ? (maxHeight - gap * 6 - 4 - 14) / 7
            : double.infinity;
        final cellSize = math
            .min(cellByWidth, cellByHeight)
            .clamp(3.0, 40.0)
            .toDouble();
        final gridWidth =
            gutter + cellSize * activityWeeks + gap * (activityWeeks - 1);
        Widget label(String text) => Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.visible,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontSize: 9,
          ),
        );
        final grid = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var weekday = 0; weekday < 7; weekday++)
              Padding(
                padding: EdgeInsets.only(bottom: weekday == 6 ? 0 : gap),
                child: Row(
                  children: [
                    SizedBox(
                      width: gutter,
                      height: cellSize,
                      child: weekday == 0 || weekday == 2 || weekday == 4
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: label(
                                DateFormat.E(locale)
                                    .format(addDays(monday, weekday)),
                              ),
                            )
                          : null,
                    ),
                    for (var week = 0; week < activityWeeks; week++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: week == activityWeeks - 1 ? 0 : gap,
                        ),
                        child: SizedBox(
                          width: cellSize,
                          height: cellSize,
                          child: cell(addDays(firstDay, week * 7 + weekday)),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                const SizedBox(width: gutter),
                for (var week = 0; week < activityWeeks; week++)
                  SizedBox(
                    width: cellSize + (week == activityWeeks - 1 ? 0 : gap),
                    child: monthWeeks[week] == null
                        ? null
                        : label(
                            DateFormat.MMM(locale)
                                .format(DateTime(2000, monthWeeks[week]!, 1)),
                          ),
                  ),
              ],
            ),
          ],
        );
        return Align(
          alignment: Alignment.center,
          child: SizedBox(width: gridWidth, child: grid),
        );
      },
    );
  }
}

/// Строка заметки в компактном списке главной ПК.
class NoteListRow extends StatelessWidget {
  const NoteListRow({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final title = note.title.trim().isEmpty
        ? l10n.noteWithoutTitle
        : note.title;
    final tags = note.tags.trim();
    final subtitle = tags.isNotEmpty
        ? tags
        : DateFormat.Hm(Localizations.localeOf(context).toLanguageTag())
              .format(note.updatedAt);

    return InkWell(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.sticky_note_2_outlined, size: 16, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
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

class _HeatmapCell extends StatelessWidget {
  const _HeatmapCell({
    required this.date,
    required this.activity,
    required this.habits,
    required this.logs,
    required this.tasks,
    required this.emptyColor,
    required this.isToday,
  });

  final DateTime date;
  final DayActivity? activity;
  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<Task> tasks;
  final Color emptyColor;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final activity = this.activity;
    if (activity == null) {
      return AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: emptyColor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message:
          '${dayKey(date)} • ${activity.habitsDone}/${activity.habitsDue} • '
          '${context.l10n.historyTasksLine(activity.tasksDone)}',
      child: Material(
        color: _heatmapColor(scheme, activity.level),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: isToday
              ? BorderSide(color: scheme.primary, width: 1.2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (_) => _ActivityDaySheet(
              date: date,
              habits: habits,
              logs: logs,
              tasks: tasks,
            ),
          ),
          child: const AspectRatio(aspectRatio: 1),
        ),
      ),
    );
  }
}

class _ActivityDaySheet extends ConsumerWidget {
  const _ActivityDaySheet({
    required this.date,
    required this.habits,
    required this.logs,
    required this.tasks,
  });

  final DateTime date;
  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final key = dayKey(date);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dayHabits = habits
        .where((habit) => !date.isBefore(parseDayKey(habit.createdDay)))
        .toList();
    final completed = dayHabits.where(
      (habit) => isCompleted(habit, logFor(logs, habit.id, key)),
    );
    final doneTasks = tasksCompletedOn(
      tasks,
      date,
      shiftMinutes: ref.watch(dayEndShiftProvider),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat.yMMMMd(locale).format(date),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.homeHabitsCompleted(completed.length),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (dayHabits.isEmpty)
              Text(context.l10n.homeNoHabitsThatDay)
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final habit in dayHabits)
                      _ActivityHabitTile(
                        habit: habit,
                        log: logFor(logs, habit.id, key),
                        due: isDueOn(habit, date),
                      ),
                  ],
                ),
              ),
            if (doneTasks.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                context.l10n.historyDoneTasksTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              for (final task in doneTasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivityHabitTile extends StatelessWidget {
  const _ActivityHabitTile({
    required this.habit,
    required this.log,
    required this.due,
  });

  final Habit habit;
  final HabitLog? log;
  final bool due;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final completed = isCompleted(habit, log);
    final frozen = isFrozen(log);
    final String status;
    if (!due) {
      status = context.l10n.habitStatusNotScheduled;
    } else if (frozen) {
      status = context.l10n.legendFrozen;
    } else if (completed) {
      status = habit.kind == HabitKind.count
          ? '${formatAmount(log?.value ?? 0)} ${habit.unit}'.trim()
          : context.l10n.legendDone;
    } else if (log != null && log?.status == LogStatus.done) {
      status =
          '${formatAmount(log?.value ?? 0)} / '
                  '${formatAmount(effectiveTarget(habit))} ${habit.unit}'
              .trim();
    } else {
      status = context.l10n.habitStatusMissed;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: Color(habit.color).withValues(alpha: 0.2),
        child: Icon(
          completed
              ? Icons.check
              : frozen
              ? Icons.ac_unit
              : Icons.circle_outlined,
          color: Color(habit.color),
        ),
      ),
      title: Text(habit.name),
      subtitle: Text(status),
      trailing: completed
          ? Icon(Icons.check_circle, color: scheme.primary)
          : null,
    );
  }
}

class ActivityLegendDot extends StatelessWidget {
  const ActivityLegendDot({
    super.key,
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
