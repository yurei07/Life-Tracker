import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:life_tracker/features/tasks/presentation/task_due.dart';
import 'package:life_tracker/features/tasks/presentation/task_editor_page.dart';
import 'package:life_tracker/features/tasks/presentation/task_subtasks.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/undo_delete.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final _controller = TextEditingController();
  final _search = TextEditingController();
  bool _todayOnly = false;

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _addQuick() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    await ref
        .read(taskRepositoryProvider)
        .addTask(title, dueDay: dayKey(ref.read(todayProvider)));
    _controller.clear();
  }

  /// Переносит все невыполненные просроченные задачи на сегодня.
  Future<void> _carryOverdue() async {
    final repo = ref.read(taskRepositoryProvider);
    final today = dayKey(ref.read(todayProvider));
    final tasks = ref.read(tasksStreamProvider).value ?? const <Task>[];
    final overdue = tasks
        .where(
          (task) =>
              !task.done &&
              task.deletedAt == null &&
              task.dueDay != null &&
              parseDayKey(task.dueDay!).isBefore(ref.read(todayProvider)),
        )
        .toList();
    if (overdue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.tasksCarryOverEmpty)),
      );
      return;
    }
    for (final task in overdue) {
      await repo.moveTaskToDay(task.id, today);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.tasksCarriedOver(overdue.length))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasksAsync = ref.watch(tasksStreamProvider);
    final tasks = tasksAsync.value;
    final subtasks = ref.watch(taskSubtasksStreamProvider).value ?? const [];
    final listEmpty = tasks != null &&
        visibleTasksList(
          tasks,
          todayOnly: _todayOnly,
          query: _search.text.toLowerCase().trim(),
          today: ref.watch(todayProvider),
        ).isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasksTitle),
        actions: [
          IconButton(
            tooltip: l10n.tasksCarryOver,
            onPressed: _carryOverdue,
            icon: const Icon(Icons.event_repeat),
          ),
          if (!listEmpty)
            IconButton(
              tooltip: l10n.tasksAdd,
              onPressed: _showAddTask,
              icon: const Icon(Icons.add_task),
            ),
        ],
      ),
      body: tasks == null
          ? loadingOrError(tasksAsync.error)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<bool>(
                          segments: [
                            ButtonSegment(
                              value: false,
                              label: Text(l10n.tasksFilterAll),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text(l10n.tasksFilterToday),
                            ),
                          ],
                          selected: {_todayOnly},
                          onSelectionChanged: (selection) =>
                              setState(() => _todayOnly = selection.first),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: l10n.tasksSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _search.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addQuick(),
                    decoration: InputDecoration(
                      hintText: l10n.tasksQuickHint,
                      prefixIcon: const Icon(Icons.add_task),
                      suffixIcon: IconButton(
                        onPressed: _addQuick,
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                Expanded(
                  child: _TaskList(
                    tasks: tasks,
                    subtasks: subtasks,
                    todayOnly: _todayOnly,
                    query: _search.text.toLowerCase().trim(),
                    onAdd: _showAddTask,
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _showAddTask() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const TaskEditorPage()));
  }
}

class ShowCompletedTasks extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final showCompletedTasksProvider = NotifierProvider<ShowCompletedTasks, bool>(
  ShowCompletedTasks.new,
);

/// Задачи, видимые в списке: фильтр «только сегодня» и поисковый запрос.
List<Task> visibleTasksList(
  List<Task> tasks, {
  required bool todayOnly,
  required String query,
  required DateTime today,
}) {
  var visible = todayOnly
      ? tasks.where((task) {
          final due = task.dueDay;
          return due == null || !parseDayKey(due).isAfter(today);
        })
      : tasks;
  if (query.isNotEmpty) {
    visible = visible.where((task) {
      return task.title.toLowerCase().contains(query) ||
          task.tags.toLowerCase().contains(query) ||
          task.notes.toLowerCase().contains(query);
    });
  }
  return visible.toList();
}

class _TaskList extends ConsumerWidget {
  const _TaskList({
    required this.tasks,
    required this.subtasks,
    required this.todayOnly,
    required this.query,
    required this.onAdd,
  });

  final List<Task> tasks;
  final List<TaskSubtask> subtasks;
  final bool todayOnly;
  final String query;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final visible = visibleTasksList(
      tasks,
      todayOnly: todayOnly,
      query: query,
      today: today,
    );

    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.tasksEmpty, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text(l10n.tasksAdd),
              ),
            ],
          ),
        ),
      );
    }

    final pending = visible.where((task) => !task.done).toList();
    final done = visible.where((task) => task.done).toList();
    final showDone = ref.watch(showCompletedTasksProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        for (final task in pending)
          _TaskCard(
            task: task,
            subtasks: subtasks.where((item) => item.taskId == task.id).toList(),
          ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () =>
                  ref.read(showCompletedTasksProvider.notifier).toggle(),
              icon: Icon(
                showDone
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              label: Text(
                showDone ? l10n.tasksHideDone : l10n.tasksShowDone(done.length),
              ),
            ),
          ),
          if (showDone)
            for (final task in done)
              _TaskCard(
                task: task,
                subtasks: subtasks
                    .where((item) => item.taskId == task.id)
                    .toList(),
              ),
        ],
      ],
    );
  }
}

class _TaskCard extends ConsumerWidget {
  const _TaskCard({required this.task, required this.subtasks});

  final Task task;
  final List<TaskSubtask> subtasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = ref.watch(todayProvider);
    final due = taskDueLabel(context, task, today: today);
    final repo = ref.read(taskRepositoryProvider);

    return Dismissible(
      key: ValueKey(task.id),
      background: _SwipeDoneBackground(direction: TextDirection.ltr),
      secondaryBackground: _SwipeDeleteBackground(scheme: scheme),
      onDismissed: (_) {
        deleteWithUndo(
          context,
          message: context.l10n.taskDeleted,
          delete: () => repo.deleteTask(task.id),
          undo: () => repo.restoreTask(task.id),
        );
      },
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          repo.setDone(task.id, !task.done);
          return false;
        }
        return true;
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openEditor(context, repo),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: task.done,
                  shape: const CircleBorder(),
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    repo.setDone(task.id, value == true);
                  },
                ),
                const SizedBox(width: 6),
                Container(
                  width: 4,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color(task.color),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.done ? scheme.onSurfaceVariant : null,
                        ),
                      ),
                      if (due != null || task.repeatEveryDays != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (due != null)
                              Flexible(
                                child: Text(
                                  due.text,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: due.overdue
                                        ? scheme.error
                                        : scheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            if (task.repeatEveryDays != null) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.repeat,
                                size: 14,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ],
                        ),
                      ],
                      if (subtasks.isNotEmpty)
                        TaskSubtaskList(
                          key: ValueKey('task-sub-${task.id}'),
                          subtasks: subtasks,
                        ),
                      if (task.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            task.tags
                                .split(',')
                                .where((tag) => tag.isNotEmpty)
                                .map((tag) => '#$tag')
                                .join('  '),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                tooltip: '',
                onSelected: (value) async {
                  if (value == 'pin') {
                    await repo.updateTask(
                      task.id,
                      TaskDraft(
                        title: task.title,
                        notes: task.notes,
                        dueDay: task.dueDay,
                        dueTime: task.dueTime,
                        priority: task.priority,
                        tags: task.tags,
                        color: task.color,
                        pinned: !task.pinned,
                        done: task.done,
                        reminderMinutes: task.reminderMinutes,
                        reminderRepeat: task.reminderRepeat,
                        repeatEveryDays: task.repeatEveryDays,
                        goalId: task.goalId,
                      ),
                    );
                    return;
                  }
                  if (value == 'reminder') {
                    await repo.setReminderEnabled(
                      task.id,
                      task.reminderMinutes == -1,
                    );
                    return;
                  }
                  if (value == 'edit') {
                    await _openEditor(context, repo);
                    return;
                  }
                  if (value != 'delete') return;
                  await deleteWithUndo(
                    context,
                    message: context.l10n.taskDeleted,
                    delete: () => repo.deleteTask(task.id),
                    undo: () => repo.restoreTask(task.id),
                  );
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'pin',
                    child: ListTile(
                      leading: Icon(
                        task.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                      ),
                      title: Text(
                        task.pinned
                            ? context.l10n.taskUnpin
                            : context.l10n.taskPin,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'reminder',
                    child: ListTile(
                      leading: Icon(
                        task.reminderMinutes == -1
                            ? Icons.notifications_off_outlined
                            : Icons.notifications_active_outlined,
                      ),
                      title: Text(
                        task.reminderMinutes == -1
                            ? context.l10n.remindEnable
                            : context.l10n.remindDisable,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: const Icon(Icons.edit_outlined),
                      title: Text(context.l10n.edit),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(context.l10n.delete),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    TaskRepository repository,
  ) async {
    final items = await repository.subtasksForTask(task.id);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskEditorPage(task: task, initialSubtasks: items),
      ),
    );
  }
}


class _SwipeDoneBackground extends StatelessWidget {
  const _SwipeDoneBackground({required this.direction});

  final TextDirection direction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: direction == TextDirection.ltr
          ? Alignment.centerLeft
          : Alignment.centerRight,
      padding: const EdgeInsets.only(left: 20),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.check,
        color: scheme.onPrimaryContainer,
      ),
    );
  }
}

class _SwipeDeleteBackground extends StatelessWidget {
  const _SwipeDeleteBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }
}
