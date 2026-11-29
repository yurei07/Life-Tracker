import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/shared/discard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/document/document_block.dart';

const _goalColors = [
  0xFF7C9BFF,
  0xFF2E7D6B,
  0xFFE07A5F,
  0xFF9C6ADE,
  0xFFD94F70,
  0xFF4A90A4,
];

const _goalIcons = <String, IconData>{
  'flag': Icons.flag,
  'fitness_center': Icons.fitness_center,
  'menu_book': Icons.menu_book,
  'directions_run': Icons.directions_run,
  'savings': Icons.savings,
  'school': Icons.school,
  'favorite': Icons.favorite,
  'work': Icons.work,
};

IconData goalIconData(String icon) => _goalIcons[icon] ?? Icons.flag;

Future<void> showGoalForm(BuildContext context, {Goal? goal}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _GoalForm(goal: goal),
    ),
  );
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({this.goal});

  final Goal? goal;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;
  late String _icon;
  late String _category;
  late int _color;
  late List<DocumentBlock> _blocks;
  int _blocksVersion = 0;
  String? _dueDay;
  bool _saving = false;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    _titleController = TextEditingController(text: goal?.title ?? '');
    _descriptionController = TextEditingController(
      text: goal?.description ?? '',
    );
    _targetController = TextEditingController(
      text: goal == null ? '100' : _formatNumber(goal.target),
    );
    _unitController = TextEditingController(text: goal?.unit ?? '%');
    _icon = goal?.icon ?? 'flag';
    _category = goal?.category ?? 'year';
    _color = goal?.color ?? _goalColors.first;
    _blocks = decodeDocumentBlocks(goal?.blocksJson);
    _dueDay = goal?.dueDay;
  }

  @override
  void setState(VoidCallback fn) {
    _touched = true;
    super.setState(fn);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.goal != null;

    return PopScope(
      canPop: !_touched,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await confirmDiscard(context);
        if (discard && mounted) Navigator.of(context).pop();
      },
      child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing
                  ? context.l10n.goalEditTitle
                  : context.l10n.goalNewTitle,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.l10n.goalTitleLabel,
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? context.l10n.goalTitleRequired
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.l10n.goalDescriptionLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _targetController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n.goalTargetLabel,
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateTarget,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    decoration: InputDecoration(
                      labelText: context.l10n.goalUnitLabel,
                      hintText: '%',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? context.l10n.goalUnitRequired
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.goalPlanTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: _insertGoalTemplate,
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(context.l10n.goalTemplate),
                ),
              ],
            ),
            const SizedBox(height: 6),
            BlockEditor(
              key: ValueKey(_blocksVersion),
              initialBlocks: _blocks,
              enabled: !_saving,
              onChanged: (blocks) => _blocks = blocks,
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.goalCategoryLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'year',
                  label: Text(context.l10n.goalCategoryYear),
                ),
                ButtonSegment(
                  value: 'month',
                  label: Text(context.l10n.goalCategoryMonth),
                ),
                ButtonSegment(
                  value: 'dream',
                  label: Text(context.l10n.goalCategoryDream),
                ),
              ],
              selected: {_category},
              onSelectionChanged: (selection) =>
                  setState(() => _category = selection.first),
            ),
            const SizedBox(height: 16),
            Text(context.l10n.goalDue, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDueDay,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(_dueDayLabel(context)),
                  ),
                ),
                if (_dueDay != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: context.l10n.goalClearDue,
                    onPressed: () => setState(() => _dueDay = null),
                    icon: const Icon(Icons.clear),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Text(context.l10n.goalIcon, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in _goalIcons.entries)
                  Tooltip(
                    message: entry.key,
                    child: ChoiceChip(
                      label: Icon(entry.value),
                      selected: _icon == entry.key,
                      onSelected: (_) => setState(() => _icon = entry.key),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.habitColorLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in _goalColors)
                  InkWell(
                    onTap: () => setState(() => _color = color),
                    borderRadius: BorderRadius.circular(24),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Color(color),
                        shape: BoxShape.circle,
                        border: _color == color
                            ? Border.all(
                                color: theme.colorScheme.onSurface,
                                width: 2,
                              )
                            : null,
                      ),
                      child: _color == color
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(context.l10n.save),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _insertGoalTemplate() {
    setState(() {
      _blocks = [
        DocumentBlock.create(DocumentBlockType.heading2)
            .copyWith(text: context.l10n.goalTplMetric),
        DocumentBlock.create().copyWith(text: context.l10n.goalTplMetricText),
        DocumentBlock.create(DocumentBlockType.heading2)
            .copyWith(text: context.l10n.goalTplSteps),
        for (var index = 1; index <= 4; index++)
          DocumentBlock.create(DocumentBlockType.todo)
              .copyWith(text: context.l10n.goalTplStep(index)),
        DocumentBlock.create(DocumentBlockType.heading2)
            .copyWith(text: context.l10n.goalTplResources),
        DocumentBlock.create(DocumentBlockType.bullet)
            .copyWith(text: context.l10n.goalTplResourcesText),
      ];
      _blocksVersion++;
    });
  }

  String? _validateTarget(String? value) {
    final target = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (target == null || !target.isFinite || target <= 0) {
      return context.l10n.goalTargetInvalid;
    }
    return null;
  }

  String _dueDayLabel(BuildContext context) {
    final dueDay = _dueDay;
    if (dueDay == null) return context.l10n.goalPickDate;
    return DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .format(parseDayKey(dueDay));
  }

  Future<void> _pickDueDay() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDay == null ? now : parseDayKey(_dueDay!),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) {
      setState(() => _dueDay = dayKey(selected));
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final target = double.parse(
      _targetController.text.trim().replaceAll(',', '.'),
    );
    final repository = ref.read(goalRepositoryProvider);
    final goal = widget.goal;
    try {
      if (goal == null) {
        await repository.addGoal(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          target: target,
          unit: _unitController.text.trim(),
          dueDay: _dueDay,
          icon: _icon,
          category: _category,
          color: _color,
          blocks: _blocks,
        );
      } else {
        await repository.updateGoal(
          goal.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          target: target,
          unit: _unitController.text.trim(),
          dueDay: _dueDay,
          icon: _icon,
          category: _category,
          color: _color,
          blocks: _blocks,
        );
      }
      _touched = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.saved)),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _formatNumber(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }
}
