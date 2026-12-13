import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/notifications/reminder_options.dart';
import 'package:life_tracker/core/notifications/reminder_rules.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/shared/discard.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:life_tracker/shared/subtask_item.dart';

class TaskEditorPage extends ConsumerStatefulWidget {
  const TaskEditorPage({super.key, this.task, this.initialSubtasks = const []});

  final Task? task;
  final List<TaskSubtask> initialSubtasks;

  @override
  ConsumerState<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends ConsumerState<TaskEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late final TextEditingController _tags;
  late String? _dueDay;
  late TimeOfDay? _dueTime;
  late String _priority;
  late int _reminder;
  late int _customReminderMinutes;
  late ReminderRepeat _reminderRepeat;
  late int _reminderWeekdays;
  late int _customReminderInterval;
  late String? _goalId;
  late int? _repeatEveryDays;
  late int _color;
  late bool _pinned;
  late bool _done;
  late final List<SubtaskItem> _subtasks;
  bool _saving = false;
  bool _touched = false;

  static const _presetOffsets = [-2, -1, 0, 5, 10, 15, 30, 60, 1440];
  static const _customOffset = -3;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _title = TextEditingController(text: task?.title ?? '');
    _notes = TextEditingController(text: task?.notes ?? '');
    _tags = TextEditingController(text: task?.tags.replaceAll(',', ', ') ?? '');
    // «Сегодня» здесь — логический день (с учётом сдвига конца дня):
    // задача, созданная ночью, относится к вчерашнему дню.
    _dueDay =
        task?.dueDay ??
        dayKey(
          logicalDayOf(
            DateTime.now(),
            shiftMinutes: ref.read(dayEndShiftProvider),
          ),
        );
    _dueTime = _parseTime(task?.dueTime);
    _priority = task?.priority ?? 'medium';
    final storedReminder = task?.reminderMinutes ?? -2;
    if (_presetOffsets.contains(storedReminder)) {
      _reminder = storedReminder;
      _customReminderMinutes = 20;
    } else {
      _reminder = _customOffset;
      _customReminderMinutes = storedReminder <= 0 ? 20 : storedReminder;
    }
    _reminderRepeat = parseReminderRepeat(task?.reminderRepeat);
    final rawMask = _maskFromReminderRaw(task?.reminderRepeat ?? '');
    _reminderWeekdays = rawMask == 0 ? 31 : rawMask;
    _customReminderInterval = _intervalFromReminderRaw(
      task?.reminderRepeat ?? '',
    );
    if (_customReminderInterval == 0) _customReminderInterval = 120;
    _goalId = task?.goalId;
    _repeatEveryDays = task?.repeatEveryDays;
    _color = task?.color ?? 0xFF6D9BFF;
    _pinned = task?.pinned ?? false;
    _done = task?.done ?? false;
    _subtasks = [
      for (final subtask in widget.initialSubtasks)
        SubtaskItem(id: subtask.id, title: subtask.title, done: subtask.done),
    ];
  }

  @override
  void setState(VoidCallback fn) {
    _touched = true;
    super.setState(fn);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _tags.dispose();
    for (final subtask in _subtasks) {
      subtask.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDay == null ? DateTime.now() : parseDayKey(_dueDay!),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _dueDay = dayKey(selected));
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
    );
    if (selected != null) setState(() => _dueTime = selected);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _saving) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(taskRepositoryProvider);
    final reminderMinutes = _reminder == _customOffset
        ? _customReminderMinutes.clamp(0, 10080)
        : _reminder;
    final reminderRepeat = _reminder <= -1
        ? 'once'
        : reminderRepeatToRaw(
            _reminderRepeat,
            weekdayMask: _reminderWeekdays,
            intervalMinutes: _customReminderInterval,
          );
    final draft = TaskDraft(
      title: _title.text.trim(),
      notes: _notes.text.trim(),
      dueDay: _dueDay,
      dueTime: _dueTime == null ? null : _formatTime(_dueTime!),
      priority: _priority,
      reminderMinutes: reminderMinutes,
      reminderRepeat: reminderRepeat,
      repeatEveryDays: _repeatEveryDays,
      goalId: _goalId,
      tags: normalizeNoteTags([_tags.text]),
      color: _color,
      pinned: _pinned,
      done: _done,
    );
    final subtasks = [
      for (var index = 0; index < _subtasks.length; index++)
        if (_subtasks[index].controller.text.trim().isNotEmpty)
          TaskSubtaskDraft(
            id: _subtasks[index].id,
            title: _subtasks[index].controller.text.trim(),
            done: _subtasks[index].done,
            sortOrder: index,
          ),
    ];

    final task = widget.task;
    if (task == null) {
      await repo.addTask(
        draft.title,
        notes: draft.notes,
        dueDay: draft.dueDay,
        dueTime: draft.dueTime,
        priority: draft.priority,
        reminderMinutes: draft.reminderMinutes,
        reminderRepeat: draft.reminderRepeat,
        repeatEveryDays: draft.repeatEveryDays,
        goalId: draft.goalId,
        tags: draft.tags,
        color: draft.color,
        pinned: draft.pinned,
        subtasks: subtasks,
      );
    } else {
      await repo.updateTask(task.id, draft, subtasks: subtasks);
    }
    _touched = false;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.saved)),
      );
    }
    if (mounted) Navigator.of(context).pop();
    } catch (error, stack) {
      debugPrint('save failed: $error\n$stack');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dueText = _dueDay == null
        ? context.l10n.taskNoDate
        : DateFormat.yMMMd(locale).format(parseDayKey(_dueDay!));
    return PopScope(
      canPop: !_touched,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await confirmDiscard(context);
        if (discard && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.task == null
              ? context.l10n.tasksAdd
              : context.l10n.taskEditTitle,
        ),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(context.l10n.save),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              autofocus: widget.task == null,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.l10n.taskTitleLabel,
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? context.l10n.taskTitleRequired
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: context.l10n.taskDetailsLabel,
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.calendar_today, size: 18),
                  label: Text(dueText),
                  onPressed: _pickDate,
                ),
                if (_dueDay != null)
                  ActionChip(
                    avatar: const Icon(Icons.schedule, size: 18),
                    label: Text(
                      _dueTime == null
                          ? context.l10n.taskAddTime
                          : _dueTime!.format(context),
                    ),
                    onPressed: _pickTime,
                  ),
                if (_dueDay != null)
                  IconButton(
                    tooltip: context.l10n.taskRemoveDate,
                    onPressed: () => setState(() {
                      _dueDay = null;
                      _dueTime = null;
                    }),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: InputDecoration(
                labelText: context.l10n.taskImportance,
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: 'high',
                  child: Text(context.l10n.priorityHigh),
                ),
                DropdownMenuItem(
                  value: 'medium',
                  child: Text(context.l10n.priorityMedium),
                ),
                DropdownMenuItem(
                  value: 'low',
                  child: Text(context.l10n.priorityLow),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _priority = value ?? 'medium'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _reminder,
              decoration: InputDecoration(
                labelText: context.l10n.remindLabel,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final value in [..._presetOffsets, _customOffset])
                  DropdownMenuItem(
                    value: value,
                    child: Text(
                      value == _customOffset
                          ? context.l10n.remindCustom
                          : reminderChoiceLabel(context, value),
                    ),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _reminder = value ?? -2),
            ),
            if (_reminder == _customOffset) ...[
              const SizedBox(height: 8),
              TextFormField(
                initialValue: '$_customReminderMinutes',
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.l10n.remindCustomMinutesLabel,
                  suffixText: context.l10n.remindMinutesSuffix,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) =>
                    _customReminderMinutes = int.tryParse(value.trim()) ?? 20,
              ),
            ],
            if (_reminder != -1) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<ReminderRepeat>(
                initialValue: _reminderRepeat,
                decoration: InputDecoration(
                  labelText: context.l10n.reminderRepeatLabel,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: ReminderRepeat.once,
                    child: Text(context.l10n.reminderRepeatOnce),
                  ),
                  DropdownMenuItem(
                    value: ReminderRepeat.daily,
                    child: Text(context.l10n.reminderRepeatDaily),
                  ),
                  DropdownMenuItem(
                    value: ReminderRepeat.weekdays,
                    child: Text(context.l10n.reminderRepeatWeekdays),
                  ),
                  DropdownMenuItem(
                    value: ReminderRepeat.weekends,
                    child: Text(context.l10n.reminderRepeatWeekends),
                  ),
                  DropdownMenuItem(
                    value: ReminderRepeat.days,
                    child: Text(context.l10n.reminderRepeatDays),
                  ),
                  DropdownMenuItem(
                    value: ReminderRepeat.interval,
                    child: Text(context.l10n.reminderRepeatInterval),
                  ),
                ],
                onChanged: (value) => setState(
                  () => _reminderRepeat = value ?? ReminderRepeat.once,
                ),
              ),
              if (_reminderRepeat == ReminderRepeat.days) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(weekdayShortLabel(context, day)),
                        selected: ((_reminderWeekdays >> (day - 1)) & 1) == 1,
                        onSelected: (selected) => setState(() {
                          _reminderWeekdays = selected
                              ? _reminderWeekdays | (1 << (day - 1))
                              : _reminderWeekdays & ~(1 << (day - 1));
                        }),
                      ),
                  ],
                ),
              ],
              if (_reminderRepeat == ReminderRepeat.interval) ...[
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: '$_customReminderInterval',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.l10n.reminderIntervalLabel,
                    suffixText: context.l10n.remindMinutesSuffix,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (value) =>
                      _customReminderInterval = int.tryParse(value.trim()) ?? 120,
                ),
              ],
            ],
            const SizedBox(height: 12),
            Consumer(
              builder: (context, ref, _) {
                final goals = ref.watch(goalsStreamProvider).value ?? const <Goal>[];
                return DropdownButtonFormField<String?>(
                  initialValue: _goalId,
                  decoration: InputDecoration(
                    labelText: context.l10n.taskGoalLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(context.l10n.taskGoalNone),
                    ),
                    for (final goal in goals)
                      DropdownMenuItem(
                        value: goal.id,
                        child: Text(
                          goal.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _goalId = value),
                );
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _repeatEveryDays,
              decoration: InputDecoration(
                labelText: context.l10n.taskRepeatLabel,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(context.l10n.taskRepeatNever),
                ),
                for (final (days, label) in [
                  (1, context.l10n.taskRepeatDaily),
                  (2, context.l10n.taskRepeat2Days),
                  (7, context.l10n.taskRepeatWeekly),
                  (14, context.l10n.taskRepeat2Weeks),
                  (30, context.l10n.taskRepeatMonthly),
                ])
                  DropdownMenuItem(value: days, child: Text(label)),
              ],
              onChanged: (value) =>
                  setState(() => _repeatEveryDays = value),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tags,
              decoration: InputDecoration(
                labelText: context.l10n.taskTagsLabel,
                hintText: context.l10n.taskTagsHint,
                border: OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.taskPinLabel),
              value: _pinned,
              onChanged: (value) => setState(() => _pinned = value),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.habitColorLabel,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                for (final color in _taskColors)
                  InkWell(
                    onTap: () => setState(() => _color = color),
                    borderRadius: BorderRadius.circular(20),
                    child: CircleAvatar(
                      backgroundColor: Color(color),
                      child: _color == color
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.taskSubtasks,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: context.l10n.taskAddItem,
                  onPressed: () =>
                      setState(() => _subtasks.add(SubtaskItem())),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            for (var index = 0; index < _subtasks.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Checkbox(
                      value: _subtasks[index].done,
                      onChanged: (value) => setState(
                        () => _subtasks[index].done = value ?? false,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _subtasks[index].controller,
                        decoration: InputDecoration(
                          hintText: context.l10n.taskItemHint(index + 1),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.taskRemoveItem,
                      onPressed: () => setState(() {
                        final removed = _subtasks.removeAt(index);
                        removed.controller.dispose();
                      }),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(context.l10n.taskSaveButton),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

const _taskColors = [
  0xFF6D9BFF,
  0xFFB58FFF,
  0xFF42BE65,
  0xFFF59E0B,
  0xFFF43F5E,
  0xFF22D3EE,
];

TimeOfDay? _parseTime(String? value) {
  if (value == null) return null;
  final parts = value.split(':');
  if (parts.length != 2) return null;
  return TimeOfDay(
    hour: int.tryParse(parts[0]) ?? 0,
    minute: int.tryParse(parts[1]) ?? 0,
  );
}

String _formatTime(TimeOfDay time) {
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

int _maskFromReminderRaw(String raw) {
  if (!raw.startsWith('days:')) return 0;
  return int.tryParse(raw.substring(5)) ?? 0;
}

int _intervalFromReminderRaw(String raw) {
  if (!raw.startsWith('interval:')) return 0;
  return int.tryParse(raw.substring(9)) ?? 0;
}
