import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';

/// Прогресс подзадач («Выполнено X из Y · Z%», кольцо) и компактный
/// раскрывающийся список с чекбоксами прямо в карточке задачи.
class TaskSubtaskList extends ConsumerStatefulWidget {
  const TaskSubtaskList({
    super.key,
    required this.subtasks,
    this.expandedByDefault = false,
    this.branch = false,
  });

  final List<TaskSubtask> subtasks;
  final bool expandedByDefault;

  /// Ветка-дерево: раскрытые подзадачи соединяются вертикальной линией
  /// с ответвлениями к чекбоксам (используется на главной).
  final bool branch;

  @override
  ConsumerState<TaskSubtaskList> createState() => _TaskSubtaskListState();
}

class _TaskSubtaskListState extends ConsumerState<TaskSubtaskList> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.expandedByDefault;
  }

  @override
  Widget build(BuildContext context) {
    final subtasks = widget.subtasks;
    if (subtasks.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final repo = ref.read(taskRepositoryProvider);
    final done = subtasks.where((subtask) => subtask.done).length;
    final share = done / subtasks.length;

    Widget subtaskRow(TaskSubtask subtask) {
      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          HapticFeedback.selectionClick();
          repo.setSubtaskDone(subtask.id, !subtask.done);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(
                subtask.done ? Icons.check_circle : Icons.circle_outlined,
                size: 18,
                color: subtask.done ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtask.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    decoration: subtask.done
                        ? TextDecoration.lineThrough
                        : null,
                    color: subtask.done ? scheme.onSurfaceVariant : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final expandedList = widget.branch
        ? Stack(
            children: [
              Positioned(
                left: 8,
                top: 6,
                bottom: 6,
                child: Container(
                  width: 1.2,
                  decoration: BoxDecoration(
                    color: scheme.outline,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final subtask in subtasks)
                    Row(
                      children: [
                        const SizedBox(width: 8),
                        Container(width: 8, height: 1.2, color: scheme.outline),
                        const SizedBox(width: 6),
                        Expanded(child: subtaskRow(subtask)),
                      ],
                    ),
                ],
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final subtask in subtasks) subtaskRow(subtask)],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: _expanded ? l10n.tasksSubtasksHide : l10n.tasksSubtasksShow,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.expand_more,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      value: share,
                      strokeWidth: 2.6,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.tasksSubtasksSummary(
                        done,
                        subtasks.length,
                        (share * 100).round(),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _expanded
              ? expandedList
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
