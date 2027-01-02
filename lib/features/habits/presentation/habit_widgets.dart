import 'package:flutter/material.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';

const habitPalette = <int>[
  0xFF2E7D6B,
  0xFF1E88E5,
  0xFF8E24AA,
  0xFFF4511E,
  0xFFE53935,
  0xFFFFB300,
  0xFF00897B,
  0xFF5E35B1,
];

String formatAmount(double value) {
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}

List<String> weekdayNames(BuildContext context) {
  final l10n = context.l10n;
  return [
    l10n.weekdayMon,
    l10n.weekdayTue,
    l10n.weekdayWed,
    l10n.weekdayThu,
    l10n.weekdayFri,
    l10n.weekdaySat,
    l10n.weekdaySun,
  ];
}

String scheduleSummary(BuildContext context, Habit habit) {
  final l10n = context.l10n;
  final names = weekdayNames(context);
  return switch (habit.scheduleKind) {
    ScheduleKind.daily => l10n.scheduleDaily,
    ScheduleKind.weekdays => [
      for (var i = 0; i < names.length; i++)
        if (((habit.weekdays >> i) & 1) == 1) names[i],
    ].join(', '),
    ScheduleKind.weekly => l10n.scheduleSummaryWeekly(habit.timesPerWeek),
  };
}

String streakText(BuildContext context, Habit habit, int count) {
  final l10n = context.l10n;
  final text = habit.scheduleKind == ScheduleKind.weekly
      ? l10n.streakWeeks(count)
      : l10n.streakDays(count);
  return count >= 3 ? '🔥 $text' : text;
}

class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Habit habit;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 6,
          height: 40,
          decoration: BoxDecoration(
            color: Color(habit.color),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        title: Text(habit.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle),
        trailing: trailing,
      ),
    );
  }
}

class CountControl extends StatelessWidget {
  const CountControl({super.key, required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          visualDensity: VisualDensity.compact,
          iconSize: 20,
          icon: Icon(
            Icons.remove_circle_outline,
            color: scheme.onSurfaceVariant,
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            formatAmount(value),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(value + 1),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          visualDensity: VisualDensity.compact,
          iconSize: 20,
          icon: Icon(Icons.add_circle_outline, color: scheme.primary),
        ),
      ],
    );
  }
}
