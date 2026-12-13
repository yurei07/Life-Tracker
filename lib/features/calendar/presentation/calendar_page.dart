import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/notifications/reminder_options.dart';
import 'package:life_tracker/core/notifications/reminder_rules.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/calendar/application/calendar_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/undo_delete.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _selected = dayKey(DateTime.now());
  String _priority = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = ref.watch(todayProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final eventsAsync = ref.watch(calendarEventsStreamProvider);
    final tasksAsync = ref.watch(tasksStreamProvider);
    final events = eventsAsync.value ?? [];
    final tasks = tasksAsync.value ?? [];
    final query = _query.toLowerCase().trim();
    bool matches(String text) =>
        query.isEmpty || text.toLowerCase().contains(query);
    final dayEvents =
        events
            .where(
              (event) =>
                  event.date == _selected &&
                  matches(event.title) &&
                  matches(event.body) &&
                  (_priority == 'all' || event.priority == _priority),
            )
            .toList()
          ..sort((a, b) {
            final at = a.time ?? '99:99';
            final bt = b.time ?? '99:99';
            return at.compareTo(bt);
          });
    final dayTasks =
        tasks
            .where(
              (task) =>
                  task.dueDay == _selected &&
                  task.deletedAt == null &&
                  matches(task.title) &&
                  (_priority == 'all' || task.priority == _priority),
            )
            .toList()
          ..sort((a, b) {
            final done = a.done == b.done ? 0 : (a.done ? 1 : -1);
            if (done != 0) return done;
            return _priorityRank(a.priority)
                .compareTo(_priorityRank(b.priority));
          });
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final start = (first.weekday - 1);
    final monthName =
        DateFormat('MMMM y', locale).format(_month)[0].toUpperCase() +
        DateFormat('MMMM y', locale).format(_month).substring(1);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navCalendar),
        actions: [
          IconButton(
            onPressed: () => setState(
              () => _month = DateTime(_month.year, _month.month - 1),
            ),
            icon: const Icon(Icons.chevron_left),
          ),
          TextButton(
            onPressed: () => setState(() {
              _month = DateTime(today.year, today.month);
              _selected = dayKey(today);
            }),
            child: Text(l10n.navToday),
          ),
          IconButton(
            onPressed: () => setState(
              () => _month = DateTime(_month.year, _month.month + 1),
            ),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEventForm(),
        icon: const Icon(Icons.event_note),
        label: Text(l10n.calendarNewEvent),
      ),
      body: eventsAsync.isLoading && events.isEmpty
          ? loadingOrError(eventsAsync.error)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Text(monthName, style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final name in [
                      context.l10n.weekdayMon,
                      context.l10n.weekdayTue,
                      context.l10n.weekdayWed,
                      context.l10n.weekdayThu,
                      context.l10n.weekdayFri,
                      context.l10n.weekdaySat,
                      context.l10n.weekdaySun,
                    ])
                      Expanded(
                        child: Center(
                          child: Text(
                            name,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                  ),
                  itemCount: start + daysInMonth,
                  itemBuilder: (context, index) {
                    if (index < start) return const SizedBox();
                    final day = index - start + 1;
                    final date = DateTime(_month.year, _month.month, day);
                    final key = dayKey(date);
                    final hasEvent = events.any((e) => e.date == key);
                    final hasTask = tasks.any(
                      (t) => t.dueDay == key && t.deletedAt == null,
                    );
                    final isSelected = key == _selected;
                    final isToday = dayKey(today) == key;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selected = key),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: isSelected
                              ? scheme.primaryContainer
                              : Colors.transparent,
                          border: isToday && !isSelected
                              ? Border.all(color: scheme.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isSelected
                                    ? scheme.onPrimaryContainer
                                    : null,
                                fontWeight: isToday ? FontWeight.w700 : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasTask)
                                  Container(
                                    width: 4,
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: scheme.primary,
                                    ),
                                  ),
                                if (hasEvent)
                                  Container(
                                    width: 4,
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: scheme.tertiary,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  DateFormat.yMMMMEEEEd(locale).format(parseDayKey(_selected)),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: context.l10n.homeSearchHint,
                    prefixIcon: Icon(Icons.search, color: scheme.primary),
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in {
                      'all': context.l10n.tasksFilterAll,
                      'high': context.l10n.priorityHigh,
                      'medium': context.l10n.priorityMedium,
                      'low': context.l10n.priorityLow,
                    }.entries)
                      FilterChip(
                        label: Text(entry.value),
                        selected: _priority == entry.key,
                        onSelected: (_) =>
                            setState(() => _priority = entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (dayTasks.isEmpty && dayEvents.isEmpty)
                  Card(
                    color: scheme.surfaceContainerLow,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            context.l10n.emptyLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _showEventForm,
                            icon: const Icon(Icons.event_note),
                            label: Text(context.l10n.calendarNewEvent),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  for (final task in dayTasks)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Checkbox(
                          value: task.done,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            ref
                                .read(taskRepositoryProvider)
                                .setDone(task.id, v == true);
                          },
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            decoration: task.done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          context.l10n.calendarTaskLabel(
                            _priorityLabel(context, task.priority),
                          ),
                          style: TextStyle(
                            color: _priorityColor(scheme, task.priority),
                          ),
                        ),
                      ),
                    ),
                  for (final event in dayEvents)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(event.color)
                              .withValues(alpha: 0.3),
                          child: Icon(
                            Icons.event,
                            color: Color(event.color),
                            size: 18,
                          ),
                        ),
                        title: Text(event.title),
                        subtitle: Text(
                          '${event.time != null && event.time!.isNotEmpty ? '${event.time} · ' : ''}'
                          '${_priorityLabel(context, event.priority)} · '
                          '${event.body.isEmpty ? context.l10n.calendarEventLabel : event.body}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _showEventForm(event: event);
                            } else if (value == 'delete') {
                              deleteWithUndo(
                                context,
                                message: context.l10n.eventDeleted,
                                delete: () => ref
                                    .read(calendarRepositoryProvider)
                                    .deleteEvent(event.id),
                                undo: () => ref
                                    .read(calendarRepositoryProvider)
                                    .restoreEvent(event.id),
                              );
                            } else if (value == 'reminder') {
                              ref
                                  .read(calendarRepositoryProvider)
                                  .updateEvent(
                                    event.id,
                                    title: event.title,
                                    body: event.body,
                                    time: event.time,
                                    priority: event.priority,
                                    color: event.color,
                                    reminderMinutes: event.reminderMinutes == -1
                                        ? -2
                                        : -1,
                                    reminderRepeat: event.reminderRepeat,
                                  );
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(context.l10n.actionEdit),
                            ),
                            PopupMenuItem(
                              value: 'reminder',
                              child: Text(
                                event.reminderMinutes == -1
                                    ? context.l10n.remindEnable
                                    : context.l10n.remindDisable,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(context.l10n.delete),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }

  Future<void> _showEventForm({CalendarEvent? event}) async {
    final title = TextEditingController(text: event?.title ?? '');
    final body = TextEditingController(text: event?.body ?? '');
    final time = TextEditingController(text: event?.time ?? '');
    var priority = event?.priority ?? 'medium';
    const presetOffsets = [-2, -1, 0, 5, 10, 15, 30, 60, 1440];
    const customOffset = -3;
    final storedReminder = event?.reminderMinutes ?? -2;
    var reminder = presetOffsets.contains(storedReminder)
        ? storedReminder
        : customOffset;
    var customReminderMinutes = storedReminder <= 0 ? 20 : storedReminder;
    var reminderRepeat = parseReminderRepeat(event?.reminderRepeat);
    var reminderWeekdays = event?.reminderRepeat.startsWith('days:') == true
        ? (int.tryParse(event!.reminderRepeat.substring(5)) ?? 31)
        : 31;
    var customInterval = event?.reminderRepeat.startsWith('interval:') == true
        ? (int.tryParse(event!.reminderRepeat.substring(9)) ?? 120)
        : 120;
    var color = event?.color ?? 0xFF6D9BFF;
    final customMinutesController = TextEditingController(
      text: '$customReminderMinutes',
    );
    final intervalController = TextEditingController(text: '$customInterval');
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final theme = Theme.of(context);
            return SingleChildScrollView(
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
                  Text(
                    event == null
                        ? context.l10n.calendarNewEvent
                        : context.l10n.calendarEditEvent,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: title,
                    decoration: InputDecoration(
                      labelText: context.l10n.taskTitleLabel,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: time,
                    decoration: InputDecoration(
                      labelText: context.l10n.calendarTimeOptional,
                      hintText: '14:00',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: body,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: context.l10n.calendarDescriptionOptional,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: reminder,
                    decoration: InputDecoration(
                      labelText: context.l10n.remindLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final value in [...presetOffsets, customOffset])
                        DropdownMenuItem(
                          value: value,
                          child: Text(
                            value == customOffset
                                ? context.l10n.remindCustom
                                : reminderChoiceLabel(context, value),
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => reminder = value ?? -2),
                  ),
                  if (reminder == customOffset)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextField(
                        keyboardType: TextInputType.number,
                        onChanged: (value) =>
                            customReminderMinutes = int.tryParse(value.trim()) ?? 20,
                        controller: customMinutesController,
                        decoration: InputDecoration(
                          labelText: context.l10n.remindCustomMinutesLabel,
                          suffixText: context.l10n.remindMinutesSuffix,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  if (reminder != -1) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<ReminderRepeat>(
                      initialValue: reminderRepeat,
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
                      onChanged: (value) => setSheetState(
                        () => reminderRepeat = value ?? ReminderRepeat.once,
                      ),
                    ),
                    if (reminderRepeat == ReminderRepeat.days)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (var day = 1; day <= 7; day++)
                              FilterChip(
                                label: Text(weekdayShortLabel(context, day)),
                                selected:
                                    ((reminderWeekdays >> (day - 1)) & 1) == 1,
                                onSelected: (selected) => setSheetState(() {
                                  reminderWeekdays = selected
                                      ? reminderWeekdays | (1 << (day - 1))
                                      : reminderWeekdays & ~(1 << (day - 1));
                                }),
                              ),
                          ],
                        ),
                      ),
                    if (reminderRepeat == ReminderRepeat.interval)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: TextField(
                          keyboardType: TextInputType.number,
                          onChanged: (value) =>
                              customInterval = int.tryParse(value.trim()) ?? 120,
                          controller: intervalController,
                          decoration: InputDecoration(
                            labelText: context.l10n.reminderIntervalLabel,
                            suffixText: context.l10n.remindMinutesSuffix,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: priority,
                    decoration: InputDecoration(
                      labelText: context.l10n.calendarImportance,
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
                        setSheetState(() => priority = value ?? 'medium'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    children: [
                      for (final item in const [
                        0xFF6D9BFF,
                        0xFF9C6ADE,
                        0xFF42BE65,
                        0xFFF59E0B,
                        0xFFF43F5E,
                        0xFF22D3EE,
                      ])
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setSheetState(() => color = item),
                          child: CircleAvatar(
                            backgroundColor: Color(item),
                            child: color == item
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        if (title.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.l10n.taskTitleRequired),
                            ),
                          );
                          return;
                        }
                        final rawTime = time.text.trim();
                        final parsedTime = parseTimeText(rawTime);
                        if (rawTime.isNotEmpty && parsedTime == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.l10n.calendarTimeInvalid,
                              ),
                            ),
                          );
                          return;
                        }
                        final storedTime = parsedTime == null
                            ? null
                            : formatTimeText(parsedTime.$1, parsedTime.$2);
                        final reminderMinutes = reminder == customOffset
                            ? customReminderMinutes.clamp(0, 10080)
                            : reminder;
                        final repeatRaw = reminder <= -1
                            ? 'once'
                            : reminderRepeatToRaw(
                                reminderRepeat,
                                weekdayMask: reminderWeekdays,
                                intervalMinutes: customInterval,
                              );
                        final repo = ref.read(calendarRepositoryProvider);
                        try {
                          if (event == null) {
                          await repo.addEvent(
                            title: title.text.trim(),
                            date: _selected,
                            body: body.text.trim(),
                            time: storedTime,
                            priority: priority,
                            reminderMinutes: reminderMinutes,
                            reminderRepeat: repeatRaw,
                            color: color,
                          );
                        } else {
                          await repo.updateEvent(
                            event.id,
                            title: title.text.trim(),
                            body: body.text.trim(),
                            time: storedTime,
                            priority: priority,
                            reminderMinutes: reminderMinutes,
                            reminderRepeat: repeatRaw,
                            color: color,
                          );
                        }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.l10n.saved)),
                            );
                            Navigator.of(context).pop(true);
                          }
                        } catch (error, stack) {
                          debugPrint('save failed: $error\n$stack');
                        }
                      },
                      child: Text(context.l10n.save),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    title.dispose();
    body.dispose();
    time.dispose();
    customMinutesController.dispose();
    intervalController.dispose();
    if (saved == true) setState(() {});
  }
}

int _priorityRank(String priority) {
  return switch (priority) {
    'high' => 0,
    'low' => 2,
    _ => 1,
  };
}

String _priorityLabel(BuildContext context, String priority) {
  return switch (priority) {
    'high' => context.l10n.priorityHigh,
    'low' => context.l10n.priorityLow,
    _ => context.l10n.priorityMedium,
  };
}

Color _priorityColor(ColorScheme scheme, String priority) {
  return switch (priority) {
    'high' => scheme.error,
    'low' => scheme.onSurfaceVariant,
    _ => scheme.primary,
  };
}
