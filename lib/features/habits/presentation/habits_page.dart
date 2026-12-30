import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/domain/habit_folders.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_detail_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_folder_widgets.dart';
import 'package:life_tracker/features/habits/presentation/habit_form_page.dart';
import 'package:life_tracker/shared/empty_with_cta.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';
import 'package:life_tracker/shared/async_view.dart';

class HabitsPage extends ConsumerStatefulWidget {
  const HabitsPage({super.key});

  @override
  ConsumerState<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends ConsumerState<HabitsPage> {
  String? _selectedFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final habitsAsync = ref.watch(habitsStreamProvider);
    final logs = ref.watch(habitLogsStreamProvider).value ?? const <HabitLog>[];
    final habits = habitsAsync.value ?? const <Habit>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitsTitle)),
      floatingActionButton: habits.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HabitFormPage()),
              ),
              icon: const Icon(Icons.add),
              label: Text(l10n.newHabit),
            ),
      body: habitsAsync.when(
        loading: () => loadingOrError(null),
        error: (error, _) => loadingOrError(error),
        data: (habits) {
          if (habits.isEmpty) {
            return EmptyWithCta(
              icon: Icons.repeat,
              text: l10n.habitsEmpty,
              actionLabel: l10n.todayAddHabit,
              onAction: () =>
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HabitFormPage()),
                  ),
            );
          }
          final visible = _selectedFolder == null
              ? habits
              : habits
                    .where((habit) => habitFolderOf(habit) == _selectedFolder)
                    .toList();
          return Column(
            children: [
              HabitFolderFilter(
                selected: _selectedFolder,
                onChanged: (folder) => setState(() => _selectedFolder = folder),
              ),
              Expanded(
                child: visible.isEmpty
                    ? Center(child: Text(l10n.habitsFolderEmpty))
                    : _HabitsList(
                        habits: visible,
                        logs: logs,
                        showSections: _selectedFolder == null,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HabitsList extends ConsumerWidget {
  const _HabitsList({
    required this.habits,
    required this.logs,
    required this.showSections,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;
  final bool showSections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(todayProvider);
    final statsById = <String, HabitStats>{
      for (final habit in habits) habit.id: computeStats(habit, logs, now),
    };
    final children = <Widget>[];
    for (final folder in habitFolders) {
      final items = habits.where((habit) => habitFolderOf(habit) == folder);
      if (items.isEmpty) continue;
      if (showSections) {
        children.add(
          Padding(
            padding: EdgeInsets.fromLTRB(4, children.isEmpty ? 4 : 20, 4, 10),
            child: Row(
              children: [
                Icon(habitFolderIcon(folder), size: 18),
                const SizedBox(width: 8),
                Text(
                  habitFolderName(context, folder).toUpperCase(),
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
      for (final habit in items) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _HabitListCard(habit: habit, stats: statsById[habit.id]!),
          ),
        );
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: children,
    );
  }
}

class _HabitListCard extends StatelessWidget {
  const _HabitListCard({required this.habit, required this.stats});

  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    return HabitCard(
      habit: habit,
      subtitle:
          '${scheduleSummary(context, habit)} · ${context.l10n.statStreak}: ${streakText(context, habit, stats.currentStreak)}',
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HabitDetailPage(habitId: habit.id)),
      ),
    );
  }
}
