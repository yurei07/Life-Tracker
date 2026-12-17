import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/gamification_provider.dart';
import 'package:life_tracker/features/gamification/application/xp_service.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/l10n/app_localizations.dart';

/// Экран прокачки: уровень и XP, щиты дисциплины, сезон с неделей
/// разгрузки, день отдыха и достижения.
class GamificationPage extends ConsumerWidget {
  const GamificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final async = ref.watch(gamificationProvider);
    final state = async.value;

    if (state == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.gamificationTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    String levelName(int level) => switch (level) {
      1 => l10n.statsLevel1,
      2 => l10n.statsLevel2,
      3 => l10n.statsLevel3,
      4 => l10n.statsLevel4,
      _ => l10n.gamLevelLabel(level),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gamificationTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.primary.withValues(alpha: 0.12),
                          border: Border.all(color: scheme.primary),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${state.level}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${l10n.gamLevelLabel(state.level)} · '
                              '${levelName(state.level)}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${state.xp} XP · '
                              '${l10n.gamXpToNext(
                                state.level + 1,
                                (state.xpForNextLevel - state.xpIntoLevel),
                              )}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: state.xpForNextLevel == 0
                                    ? 1
                                    : (state.xpIntoLevel /
                                          state.xpForNextLevel)
                                          .clamp(0.0, 1.0),
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _BadgeChip(
                        icon: Icons.shield_outlined,
                        label: '${l10n.gamShields}: ${state.shields}',
                        highlight: state.shields > 0,
                      ),
                      _BadgeChip(
                        icon: Icons.local_fire_department_outlined,
                        label: l10n.gamRhythm(state.rhythm),
                        highlight: state.rhythm >= 7,
                      ),
                      if (state.returnBonus)
                        _BadgeChip(
                          icon: Icons.bolt_rounded,
                          label: l10n.gamReturnBonus,
                          highlight: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_month_outlined, size: 20,
                          color: scheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.gamSeasonWeek(state.season.week),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        l10n.gamSeasonDay(state.season.dayOfCycle),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: state.season.dayOfCycle / seasonLengthDays,
                      minHeight: 5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (state.season.isRecovery)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.spa_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.gamRecovery,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  l10n.gamRecoveryHint,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      l10n.gamSeasonHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: state.restToday
                  ? Row(
                      children: [
                        Icon(Icons.bedtime_outlined,
                            color: scheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.gamRestActive,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(xpServiceProvider)
                                .unmarkRestDay();
                            ref.invalidate(gamificationProvider);
                          },
                          child: Text(l10n.gamRestUndo),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.gamRestTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.gamRestHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          onPressed: () => _confirmRestDay(context, ref),
                          icon: const Icon(Icons.bedtime_outlined),
                          label: Text(l10n.gamRestButton),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.gamAchievements,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final achievement in state.achievements)
                        _AchievementTile(
                          achievement: achievement,
                          unlockedLabel: l10n.gamUnlocked,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.gamHistory,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (state.events.isEmpty)
                    Text(
                      l10n.gamNoEvents,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  else
                    for (final event in state.events.take(20))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 56,
                              child: Text(
                                event.delta > 0
                                    ? '+${event.delta}'
                                    : '${event.delta}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: event.delta > 0
                                      ? scheme.primary
                                      : scheme.error,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _eventLabel(l10n, event),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              DateFormat.MMMEd(locale).format(
                                parseDayKey(event.day),
                              ),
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
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRestDay(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.gamRestConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.gamRestButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(xpServiceProvider).markRestDay();
    ref.invalidate(gamificationProvider);
  }

  static String _eventLabel(AppLocalizations l10n, XpEvent event) {
    return switch (event.kind) {
      'task' => l10n.gamEventTask,
      'task_undo' => l10n.gamEventTaskUndo,
      'subtask' => l10n.gamEventSubtask,
      'subtask_undo' => l10n.gamEventSubtaskUndo,
      'habit' => l10n.gamEventHabit,
      'habit_undo' => l10n.gamEventHabitUndo,
      'milestone' => l10n.gamEventMilestone,
      'milestone_undo' => l10n.gamEventMilestoneUndo,
      'goal' => l10n.gamEventGoal,
      'goal_undo' => l10n.gamEventGoalUndo,
      'penalty' => l10n.gamEventPenalty,
      'shield' => l10n.gamEventShield,
      'rest' => l10n.gamEventRest,
      _ => event.kind,
    };
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.icon, required this.label, this.highlight = false});

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlight ? scheme.primary.withValues(alpha: 0.1) : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: highlight ? scheme.primary : scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: highlight ? scheme.primary : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement, required this.unlockedLabel});

  final Achievement achievement;
  final String unlockedLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (name, description, icon) = switch (achievement.id) {
      'firstTask' => (l10n.achFirstTask, l10n.achFirstTaskDesc, Icons.looks_one_outlined),
      'rhythm7' => (l10n.achRhythm7, l10n.achRhythm7Desc, Icons.local_fire_department_outlined),
      'level5' => (l10n.achLevel5, l10n.achLevel5Desc, Icons.military_tech_outlined),
      'firstGoal' => (l10n.achFirstGoal, l10n.achFirstGoalDesc, Icons.flag_outlined),
      'comeback' => (l10n.achComeback, l10n.achComebackDesc, Icons.bolt_rounded),
      _ => (l10n.achFirstSeason, l10n.achFirstSeasonDesc, Icons.calendar_month_outlined),
    };
    final unlocked = achievement.unlocked;

    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: unlocked ? scheme.primary.withValues(alpha: 0.08) : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: unlocked ? scheme.primary.withValues(alpha: 0.5) : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 22,
            color: unlocked ? scheme.primary : scheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: unlocked ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unlocked ? unlockedLabel : description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
