import 'package:flutter/material.dart';
import 'package:life_tracker/features/habits/domain/habit_folders.dart';
import 'package:life_tracker/features/habits/presentation/habit_folder_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/shared/discard.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/habits/domain/habit_logic.dart';
import 'package:life_tracker/features/habits/presentation/habit_widgets.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/subtask_item.dart';
import 'package:life_tracker/shared/document/document_block.dart';

const _allDays = 0x7F;

class HabitFormPage extends ConsumerStatefulWidget {
  const HabitFormPage({super.key, this.habit});

  final Habit? habit;

  @override
  ConsumerState<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends ConsumerState<HabitFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _targetController;
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late final TextEditingController _unitController;
  late HabitKind _kind;
  late HabitDifficulty _difficulty;
  late ScheduleKind _schedule;
  late int _weekdays;
  late int _timesPerWeek;
  late int _color;
  String? _reminderTime;
  late String _folder;
  late List<DocumentBlock> _blocks;
  final List<SubtaskItem> _subtasks = [];
  final List<SlotItem> _slots = [];
  bool _saving = false;
  bool _touched = false;
  bool _subtasksLoaded = false;
  bool _slotsLoaded = false;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _nameController = TextEditingController(text: habit?.name ?? '');
    _descriptionController = TextEditingController(
      text: habit?.description ?? '',
    );
    _blocks = decodeDocumentBlocks(habit?.blocksJson);
    if (habit == null) {
      _subtasksLoaded = true;
    } else {
      _loadSubtasks(habit.id);
      _loadSlots(habit.id);
    }
    _targetController = TextEditingController(
      text: formatAmount(habit?.target ?? 1.0),
    );
    _minController = TextEditingController(
      text: habit?.minTarget == null ? '' : formatAmount(habit!.minTarget!),
    );
    _maxController = TextEditingController(
      text: habit?.maxTarget == null ? '' : formatAmount(habit!.maxTarget!),
    );
    _unitController = TextEditingController(text: habit?.unit ?? '');
    _kind = habit?.kind ?? HabitKind.check;
    _difficulty = habit == null
        ? HabitDifficulty.norm
        : habitDifficultyOf(habit);
    _schedule = habit?.scheduleKind ?? ScheduleKind.daily;
    _weekdays = habit?.weekdays ?? _allDays;
    _timesPerWeek = habit?.timesPerWeek ?? 3;
    _color = habit?.color ?? habitPalette.first;
    _reminderTime = habit?.reminderTime;
    _folder = habit == null ? 'personal' : habitFolderOf(habit);
  }

  @override
  void setState(VoidCallback fn) {
    _touched = true;
    super.setState(fn);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    _minController.dispose();
    _maxController.dispose();
    _unitController.dispose();
    for (final subtask in _subtasks) {
      subtask.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSubtasks(String habitId) async {
    try {
      final items = await ref
          .read(habitRepositoryProvider)
          .subtasksForHabit(habitId);
      if (!mounted) return;
      setState(() {
        _subtasks.addAll([
          for (final item in items)
            SubtaskItem(id: item.id, title: item.title, done: item.done),
        ]);
      });
    } finally {
      if (mounted) setState(() => _subtasksLoaded = true);
    }
  }

  Future<void> _loadSlots(String habitId) async {
    try {
      final items = await ref
          .read(habitRepositoryProvider)
          .slotsForHabit(habitId);
      if (!mounted) return;
      setState(() {
        _slots.addAll([
          for (final item in items)
            SlotItem(
              id: item.id,
              weekday: item.weekday,
              time: item.time,
              topic: item.topic,
            ),
        ]);
      });
    } finally {
      if (mounted) setState(() => _slotsLoaded = true);
    }
  }

  Future<void> _save() async {
    if (!_subtasksLoaded) return;
    final l10n = context.l10n;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_schedule == ScheduleKind.weekdays && _weekdays == 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.habitWeekdaysRequired)));
      return;
    }

    final target = _kind == HabitKind.count
        ? (double.tryParse(_targetController.text.replaceAll(',', '.')) ?? 1.0)
        : 1.0;
    final minTarget = _parseThreshold(_minController);
    final maxTarget = _parseThreshold(_maxController);
    if (_kind == HabitKind.count &&
        ((minTarget != null && minTarget > target) ||
            (maxTarget != null && maxTarget < target))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.habitDifficultyInvalid)),
      );
      return;
    }

    final draft = HabitDraft(
      name: _nameController.text.trim(),
      kind: _kind,
      target: target,
      minTarget: _kind == HabitKind.count ? minTarget : null,
      maxTarget: _kind == HabitKind.count ? maxTarget : null,
      difficulty: _difficulty,
      unit: _kind == HabitKind.count ? _unitController.text.trim() : '',
      schedule: _schedule,
      weekdays: _schedule == ScheduleKind.weekdays ? _weekdays : _allDays,
      timesPerWeek: _timesPerWeek,
      color: _color,
      description: _descriptionController.text.trim(),
      blocks: _blocks,
      reminderTime: _reminderTime,
      folder: _folder,
    );

    setState(() => _saving = true);
    try {
      final repo = ref.read(habitRepositoryProvider);
      final habit = widget.habit;
      final id = habit?.id ?? await repo.createHabit(draft);
      if (habit != null) await repo.updateHabit(id, draft);
      await repo.saveSubtasks(id, [
        for (var index = 0; index < _subtasks.length; index++)
          if (_subtasks[index].controller.text.trim().isNotEmpty)
            HabitSubtaskDraft(
              id: _subtasks[index].id,
              title: _subtasks[index].controller.text.trim(),
              done: _subtasks[index].done,
              sortOrder: index,
            ),
      ]);
      await repo.saveSlots(id, [
        for (final slot in _slots)
          HabitSlotDraft(
            id: slot.id,
            weekday: slot.weekday,
            time: slot.time,
            topic: slot.controller.text.trim(),
          ),
      ]);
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
    final l10n = context.l10n;
    final names = weekdayNames(context);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final isEditing = widget.habit != null;

    return PopScope(
      canPop: !_touched || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await confirmDiscard(context);
        if (discard && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? l10n.habitEditTitle : l10n.habitNewTitle),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.habitNameLabel),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? l10n.habitNameRequired
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: context.l10n.habitWhyLabel,
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            _SectionTitle(l10n.habitFolderLabel),
            HabitFolderPicker(
              selected: _folder,
              onChanged: (folder) => setState(() => _folder = folder),
            ),
            const SizedBox(height: 24),
            _SectionTitle(l10n.habitTypeLabel),
            SegmentedButton<HabitKind>(
              segments: [
                ButtonSegment(
                  value: HabitKind.check,
                  label: Text(l10n.habitTypeCheck),
                ),
                ButtonSegment(
                  value: HabitKind.count,
                  label: Text(l10n.habitTypeCount),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (selection) =>
                  setState(() => _kind = selection.first),
            ),
            if (_kind == HabitKind.count) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.habitTargetLabel,
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(
                          (value ?? '').replaceAll(',', '.'),
                        );
                        return (parsed == null || parsed <= 0)
                            ? l10n.habitTargetInvalid
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: InputDecoration(
                        labelText: l10n.habitUnitLabel,
                        hintText: l10n.habitUnitHint,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _minController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.habitMinTargetLabel,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _maxController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.habitMaxTargetLabel,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionTitle(l10n.habitDifficultyLabel),
              SegmentedButton<HabitDifficulty>(
                segments: [
                  ButtonSegment(
                    value: HabitDifficulty.min,
                    label: Text(l10n.habitDifficultyMin),
                  ),
                  ButtonSegment(
                    value: HabitDifficulty.norm,
                    label: Text(l10n.habitDifficultyNorm),
                  ),
                  ButtonSegment(
                    value: HabitDifficulty.max,
                    label: Text(l10n.habitDifficultyMax),
                  ),
                ],
                selected: {_difficulty},
                onSelectionChanged: (selection) =>
                    setState(() => _difficulty = selection.first),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.habitDifficultyHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 24),
            _SectionTitle(l10n.habitScheduleLabel),
            SegmentedButton<ScheduleKind>(
              segments: [
                ButtonSegment(
                  value: ScheduleKind.daily,
                  label: Text(l10n.scheduleDaily),
                ),
                ButtonSegment(
                  value: ScheduleKind.weekdays,
                  label: Text(l10n.scheduleWeekdays),
                ),
                ButtonSegment(
                  value: ScheduleKind.weekly,
                  label: Text(l10n.scheduleWeekly),
                ),
              ],
              selected: {_schedule},
              onSelectionChanged: (selection) =>
                  setState(() => _schedule = selection.first),
            ),
            if (_schedule == ScheduleKind.weekdays) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < names.length; i++)
                    FilterChip(
                      label: Text(names[i]),
                      selected: ((_weekdays >> i) & 1) == 1,
                      onSelected: (selected) => setState(() {
                        _weekdays = selected
                            ? _weekdays | (1 << i)
                            : _weekdays & ~(1 << i);
                      }),
                    ),
                ],
              ),
            ],
            if (_schedule == ScheduleKind.weekly) ...[
              const SizedBox(height: 8),
              Text(l10n.habitTimesPerWeekLabel(_timesPerWeek)),
              Slider(
                value: _timesPerWeek.toDouble(),
                min: 1,
                max: 7,
                divisions: 6,
                label: '$_timesPerWeek',
                onChanged: (value) =>
                    setState(() => _timesPerWeek = value.round()),
              ),
            ],
            const SizedBox(height: 24),
            _SectionTitle(l10n.habitColorLabel),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final color in habitPalette)
                  GestureDetector(
                    onTap: () => setState(() => _color = color),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: Color(color),
                      child: _color == color
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_outlined),
              title: Text(context.l10n.habitReminderLabel),
              trailing: Text(_reminderTime ?? context.l10n.habitReminderOff),
              onTap: () async {
                final parts = (_reminderTime ?? '20:00').split(':');
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(
                    hour: int.parse(parts[0]),
                    minute: int.parse(parts[1]),
                  ),
                );
                if (picked == null) return;
                setState(() {
                  _reminderTime =
                      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                });
              },
            ),
            if (_reminderTime != null)
              TextButton(
                onPressed: () => setState(() => _reminderTime = null),
                child: Text(context.l10n.remindOff),
              ),
            _SectionTitle(context.l10n.habitStructureTitle),
            BlockEditor(
              initialBlocks: _blocks,
              enabled: !_saving,
              onChanged: (blocks) => _blocks = blocks,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: _SectionTitle(context.l10n.habitItemsTitle)),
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
                          hintText: context.l10n.habitItemHint(index + 1),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        final removed = _subtasks.removeAt(index);
                        removed.controller.dispose();
                      }),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: _SectionTitle(context.l10n.habitSlotsTitle)),
                IconButton.filledTonal(
                  tooltip: context.l10n.taskAddItem,
                  onPressed: () =>
                      setState(() => _slots.add(SlotItem(weekday: 1))),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (_slots.isEmpty)
              Text(
                context.l10n.habitSlotsHint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            for (var index = 0; index < _slots.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 108,
                      child: DropdownButtonFormField<int>(
                        initialValue: _slots[index].weekday,
                        isDense: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                        ),
                        items: [
                          for (var day = 1; day <= 7; day++)
                            DropdownMenuItem(
                              value: day,
                              child: Text(names[day - 1]),
                            ),
                        ],
                        onChanged: (value) => setState(
                          () => _slots[index].weekday = value ?? 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () async {
                        final selected = await showTimePicker(
                          context: context,
                          initialTime: _parseSlotTime(_slots[index].time) ??
                              const TimeOfDay(hour: 15, minute: 0),
                        );
                        if (selected != null) {
                          setState(() {
                            _slots[index].time =
                                '${selected.hour.toString().padLeft(2, '0')}:'
                                '${selected.minute.toString().padLeft(2, '0')}';
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _slots[index].time ?? '--:--',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _slots[index].controller,
                        decoration: InputDecoration(
                          hintText: context.l10n.habitSlotTopicHint,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        final removed = _slots.removeAt(index);
                        removed.controller.dispose();
                      }),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving || !_subtasksLoaded || !_slotsLoaded ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

double? _parseThreshold(TextEditingController controller) {
  final text = controller.text.trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text.replaceAll(',', '.'));
  return (parsed == null || parsed <= 0) ? null : parsed;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

TimeOfDay? _parseSlotTime(String? value) {
  if (value == null || !value.contains(':')) return null;
  final parts = value.split(':');
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return TimeOfDay(hour: hour, minute: minute);
}
