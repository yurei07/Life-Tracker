import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/goals/presentation/goal_detail_page.dart';
import 'package:life_tracker/features/graph/domain/graph_builder.dart';
import 'package:life_tracker/features/graph/presentation/graph_view.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/presentation/habit_detail_page.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/tasks/presentation/task_editor_page.dart';
import 'package:life_tracker/shared/info_hint.dart';

/// Полноэкранный граф связей: зум, перемещение и переход к карточке
/// по тапу на узел.
class GraphPage extends ConsumerWidget {
  const GraphPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final goals = ref.watch(goalsStreamProvider).value ?? const <Goal>[];
    final tasks = ref.watch(tasksStreamProvider).value ?? const <Task>[];
    final habits = ref.watch(habitsStreamProvider).value ?? const <Habit>[];
    final notes = ref.watch(notesStreamProvider).value ?? const <Note>[];
    final graph = buildRelationsGraph(
      goals: goals,
      tasks: tasks,
      habits: habits,
      notes: notes,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        foregroundColor: Colors.white,
        title: Text(
          l10n.homeWidgetGraph,
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          InfoHintButton(
            title: l10n.graphHintTitle,
            lines: [l10n.graphHint1, l10n.graphHint2, l10n.graphHint3],
          ),
        ],
      ),
      body: graph.nodes.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l10n.graphEmpty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: GraphView(
                      graph: graph,
                      onNodeTap: (node) => _open(context, node, goals, tasks, habits, notes),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        GraphLegendDot(label: l10n.noteLinkGoal, accent: true),
                        GraphLegendDot(label: l10n.noteLinkTask),
                        GraphLegendDot(label: l10n.navHabits),
                        GraphLegendDot(label: l10n.noteCategoryNote),
                        GraphLegendDot(label: l10n.noteToolbarTag, outline: true),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  void _open(
    BuildContext context,
    GraphNode node,
    List<Goal> goals,
    List<Task> tasks,
    List<Habit> habits,
    List<Note> notes,
  ) {
    final parts = node.id.split(':');
    if (parts.length < 2) return;
    final id = parts.sublist(1).join(':');
    switch (node.kind) {
      case GraphNodeKind.goal:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GoalDetailPage(goalId: id)),
        );
      case GraphNodeKind.task:
        final task = tasks.where((task) => task.id == id).firstOrNull;
        if (task != null) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => TaskEditorPage(task: task)),
          );
        }
      case GraphNodeKind.habit:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => HabitDetailPage(habitId: id)),
        );
      case GraphNodeKind.note:
        final note = notes.where((note) => note.id == id).firstOrNull;
        if (note != null) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
          );
        }
      case GraphNodeKind.tag:
        break;
    }
  }
}
