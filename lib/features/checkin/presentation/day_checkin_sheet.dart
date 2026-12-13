import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/checkin/application/day_entry_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';

const _moodIcons = [
  Icons.sentiment_very_dissatisfied,
  Icons.sentiment_dissatisfied,
  Icons.sentiment_neutral,
  Icons.sentiment_satisfied,
  Icons.sentiment_very_satisfied,
];

/// Быстрый чек-ин дня (~15 секунд): настроение, энергия, сон, ключевые
/// привычки и короткая заметка. Открывается с главной, из палитры команд
/// и по Ctrl+K. Ключевые привычки отмечаются сразу (setValue), поля
/// чек-ина сохраняются кнопкой.
Future<void> showDayCheckInSheet(BuildContext context, WidgetRef ref) async {
  final theme = Theme.of(context);
  final repo = ref.read(dayEntryRepositoryProvider);
  final habitRepo = ref.read(habitRepositoryProvider);
  final today = ref.read(todayProvider);
  final day = dayKey(today);
  final habits = ref.read(habitsStreamProvider).value ?? const <Habit>[];
  final logs = ref.read(habitLogsStreamProvider).value ?? const <HabitLog>[];
  final entry = await repo.entryForDay(day);
  if (!context.mounted) return;

  var mood = entry?.mood;
  var energy = entry?.energy;
  var sleep = entry?.sleepHours ?? 7.0;
  final note = TextEditingController(text: entry?.note ?? '');
  // Ключевые привычки дня: всё, что запланировано на сегодня.
  final dayHabits = habits.where((habit) => isDueOn(habit, today)).take(6);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final l10n = sheetContext.l10n;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                20 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.checkinSheetTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.checkinMood, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (var value = 1; value <= 5; value++)
                        IconButton.filledTonal(
                          isSelected: mood == value,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setSheetState(
                              () => mood = mood == value ? null : value,
                            );
                          },
                          icon: Icon(_moodIcons[value - 1]),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.checkinEnergy, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var value = 1; value <= 5; value++)
                        FilterChip(
                          label: Text('$value'),
                          selected: energy == value,
                          onSelected: (selected) {
                            HapticFeedback.selectionClick();
                            setSheetState(
                              () => energy = selected
                                  ? value
                                  : (energy == value ? null : energy),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${l10n.checkinSleep}: ${sleep.toStringAsFixed(1)}',
                    style: theme.textTheme.labelLarge,
                  ),
                  Slider(
                    value: sleep,
                    min: 0,
                    max: 14,
                    divisions: 28,
                    label: sleep.toStringAsFixed(1),
                    onChanged: (value) =>
                        setSheetState(() => sleep = value),
                  ),
                  if (dayHabits.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.checkinHabitsSection,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    for (final habit in dayHabits)
                      if (habit.kind == HabitKind.check)
                        _HabitCheckRow(
                          habit: habit,
                          completed: isCompleted(
                            habit,
                            logFor(logs, habit.id, day),
                          ),
                          onChanged: (checked) {
                            HapticFeedback.selectionClick();
                            habitRepo.setValue(habit.id, day, checked ? 1 : 0);
                          },
                        )
                      else
                        _HabitCountRow(
                          habit: habit,
                          value: _countValue(logs, habit, day),
                          onChanged: (next) {
                            HapticFeedback.selectionClick();
                            habitRepo.setValue(habit.id, day, next);
                          },
                        ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: note,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.checkinNoteLabel,
                      hintText: l10n.checkinNoteHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        await repo.saveEntry(
                          day: day,
                          mood: mood,
                          energy: energy,
                          sleepHours: sleep,
                          note: note.text.trim(),
                        );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      icon: const Icon(Icons.check),
                      label: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  note.dispose();
}

class _HabitCheckRow extends StatelessWidget {
  const _HabitCheckRow({
    required this.habit,
    required this.completed,
    required this.onChanged,
  });

  final Habit habit;
  final bool completed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        habit.name,
        style: TextStyle(
          decoration: completed ? TextDecoration.lineThrough : null,
        ),
      ),
      value: completed,
      onChanged: (value) => onChanged(value ?? false),
    );
  }
}

class _HabitCountRow extends StatelessWidget {
  const _HabitCountRow({
    required this.habit,
    required this.value,
    required this.onChanged,
  });

  final Habit habit;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(habit.name),
      trailing: CountControl(value: value, onChanged: onChanged),
    );
  }
}

double _countValue(List<HabitLog> logs, Habit habit, String day) {
  final log = logFor(logs, habit.id, day);
  return log != null && log.status == LogStatus.done ? log.value : 0.0;
}
