import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/gamification/application/gamification_provider.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';
import 'package:life_tracker/features/graph/presentation/graph_page.dart';
import 'package:life_tracker/features/graph/presentation/graph_view.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/today/domain/day_progress.dart';
import 'package:life_tracker/features/today/presentation/home_cards.dart';
import 'package:life_tracker/l10n/app_localizations.dart';

const _nothingRed = Color(0xFFD71920);

/// Режим `life-tracker --widget`: маленькое окно без рамок в стиле
/// Nothing OS — сводка дня, уровень XP и живой компактный граф связей.
class WidgetWindowApp extends ConsumerWidget {
  const WidgetWindowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _nothingRed,
      brightness: Brightness.dark,
      surface: const Color(0xFF0A0A0A),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        fontFamily: 'Inter',
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: ref.watch(localeProvider),
      home: const WidgetWindowPage(),
    );
  }
}

class WidgetWindowPage extends ConsumerWidget {
  const WidgetWindowPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = ref.watch(todayProvider);
    final gam = ref.watch(gamificationProvider).value;
    final habits = ref.watch(habitsStreamProvider).value ?? const <Habit>[];
    final logs = ref.watch(habitLogsStreamProvider).value ?? const <HabitLog>[];
    final tasks = ref.watch(tasksStreamProvider).value ?? const <Task>[];
    final goals = ref.watch(goalsStreamProvider).value ?? const <Goal>[];
    final notes = ref.watch(notesStreamProvider).value ?? const <Note>[];
    final includeHabits = ref.watch(includeHabitsInDayProgressProvider);
    final progress = computeDayProgress(
      tasks: tasks,
      habits: habits,
      logs: logs,
      today: today,
      includeHabits: includeHabits,
    );
    final graph = buildRelationsGraph(
      goals: goals,
      tasks: tasks,
      habits: habits,
      notes: notes,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _nothingRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      DateFormat('EEEE, d MMMM', 'ru').format(today),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  if (gam != null)
                    Text(
                      'LVL ${gam.level} · ${gam.xp} XP',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              DayProgressCard(
                subtitle: progress.allDone
                    ? l10n.homeAllDone
                    : l10n.homeWidgetDayProgress,
                percent: progress.percent,
                tasksDone: progress.tasksDone,
                tasksTotal: progress.tasksTotal,
                habitsDone: progress.habitsDone,
                habitsTotal: progress.habitsTotal,
                showHabits: includeHabits,
              ),
              const SizedBox(height: 8),
              if (graph.nodes.isNotEmpty)
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GraphView(
                          graph: graph,
                          interactive: false,
                          compact: true,
                          onNodeTap: (node) => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const GraphPage(),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: Material(
                            color: scheme.surface.withValues(alpha: 0.9),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const GraphPage(),
                                ),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(Icons.open_in_full, size: 14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Center(
                    child: Text(
                      l10n.graphEmpty,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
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
