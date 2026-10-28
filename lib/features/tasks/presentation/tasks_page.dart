import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/tasks/presentation/task_due.dart';
import 'package:life_tracker/shared/async_view.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key});

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  final _controller = TextEditingController();
  bool _todayOnly = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addQuick() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    await ref
        .read(taskRepositoryProvider)
        .addTask(title, dueDay: dayKey(DateTime.now()));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasksAsync = ref.watch(tasksStreamProvider);
    final tasks = tasksAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasksTitle),
        actions: [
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
                    todayOnly: _todayOnly,
                    onAdd: _showAddTask,
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _showAddTask() async {
    final l10n = context.l10n;
    final titleController = TextEditingController();
    String? dueDay = dayKey(DateTime.now());

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final theme = Theme.of(context);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.tasksAdd, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.taskTitleLabel,
                      hintText: l10n.taskTitleHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.taskDueLabel, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(l10n.tasksDueToday),
                        selected: dueDay == dayKey(DateTime.now()),
                        onSelected: (_) => setSheetState(
                          () => dueDay = dayKey(DateTime.now()),
                        ),
                      ),
                      ChoiceChip(
                        label: Text(l10n.tasksDueTomorrow),
                        selected: dueDay == dayKey(addDays(DateTime.now(), 1)),
                        onSelected: (_) => setSheetState(
                          () => dueDay = dayKey(addDays(DateTime.now(), 1)),
                        ),
                      ),
                      ChoiceChip(
                        label: Text(l10n.tasksNoDue),
                        selected: dueDay == null,
                        onSelected: (_) => setSheetState(() => dueDay = null),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final title = titleController.text.trim();
                        if (title.isEmpty) return;
                        await ref
                            .read(taskRepositoryProvider)
                            .addTask(title, dueDay: dueDay);
                        if (context.mounted) Navigator.of(context).pop(true);
                      },
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    titleController.dispose();
    if (created == true) setState(() {});
  }
}

class _TaskList extends ConsumerWidget {
  const _TaskList({
    required this.tasks,
    required this.todayOnly,
    required this.onAdd,
  });

  final List<Task> tasks;
  final bool todayOnly;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = dayOf(DateTime.now());
    final visible = todayOnly
        ? tasks.where((task) {
            final due = task.dueDay;
            return due == null || !parseDayKey(due).isAfter(today);
          })
        : tasks;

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        for (final task in pending) _TaskCard(task: task),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              l10n.tasksSectionDone,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final task in done) _TaskCard(task: task),
        ],
      ],
    );
  }
}

class _TaskCard extends ConsumerWidget {
  const _TaskCard({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final due = taskDueLabel(context, task);
    final repo = ref.read(taskRepositoryProvider);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => repo.setDone(task.id, !task.done),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Checkbox(
                value: task.done,
                shape: const CircleBorder(),
                onChanged: (value) => repo.setDone(task.id, value == true),
              ),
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
                    if (due != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        due.text,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: due.overdue ? scheme.error : scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: '',
                onSelected: (value) async {
                  if (value != 'delete') return;
                  final l10n = context.l10n;
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(l10n.taskDeleteTitle),
                      content: Text(l10n.taskDeleteBody),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(l10n.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: Text(l10n.delete),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await repo.deleteTask(task.id);
                  }
                },
                itemBuilder: (context) => [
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
    );
  }
}
