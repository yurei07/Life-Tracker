import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_detail_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_form_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';
import 'package:life_tracker/shared/async_view.dart';

class HabitsPage extends ConsumerWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final habitsAsync = ref.watch(habitsStreamProvider);
    final logs = ref.watch(habitLogsStreamProvider).value ?? const <HabitLog>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const HabitFormPage())),
        icon: const Icon(Icons.add),
        label: Text(l10n.newHabit),
      ),
      body: habitsAsync.when(
        loading: () => loadingOrError(null),
        error: (error, _) => loadingOrError(error),
        data: (habits) {
          if (habits.isEmpty) {
            return Center(child: Text(l10n.habitsEmpty));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: habits.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final habit = habits[index];
              final stats = computeStats(habit, logs, DateTime.now());
              return HabitCard(
                habit: habit,
                subtitle:
                    '${scheduleSummary(context, habit)} · ${l10n.statStreak}: ${streakText(context, habit, stats.currentStreak)}',
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HabitDetailPage(habitId: habit.id),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
