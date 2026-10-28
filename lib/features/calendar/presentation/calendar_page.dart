import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/features/calendar/application/calendar_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/shared/async_view.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _selected = dayKey(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final eventsAsync = ref.watch(calendarEventsStreamProvider);
    final tasksAsync = ref.watch(tasksStreamProvider);
    final events = eventsAsync.value ?? [];
    final tasks = tasksAsync.value ?? [];
    final dayEvents = events.where((e) => e.date == _selected).toList()
      ..sort((a, b) {
        final at = a.time ?? '99:99';
        final bt = b.time ?? '99:99';
        return at.compareTo(bt);
      });
    final dayTasks = tasks
        .where((t) => t.dueDay == _selected && t.deletedAt == null)
        .toList()
      ..sort((a, b) => a.done ? 1 : -1);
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
              _month = DateTime(DateTime.now().year, DateTime.now().month);
              _selected = dayKey(DateTime.now());
            }),
            child: Text(l10n.todayAddHabit),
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
        onPressed: _addEvent,
        icon: const Icon(Icons.event_note),
        label: Text(l10n.save),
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
                    for (final name in ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'])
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
                    final hasTask =
                        tasks.any((t) => t.dueDay == key && t.deletedAt == null);
                    final isSelected = key == _selected;
                    final isToday = dayKey(DateTime.now()) == key;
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
                                    margin: const EdgeInsets.symmetric(horizontal: 1),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: scheme.primary,
                                    ),
                                  ),
                                if (hasEvent)
                                  Container(
                                    width: 4,
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(horizontal: 1),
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
                const SizedBox(height: 12),
                if (dayTasks.isEmpty && dayEvents.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Пусто',
                        style: TextStyle(color: scheme.onSurfaceVariant),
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
                          onChanged: (v) => ref
                              .read(taskRepositoryProvider)
                              .setDone(task.id, v == true),
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            decoration:
                                task.done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: const Text('Задача'),
                      ),
                    ),
                  for (final event in dayEvents)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(event.color).withValues(alpha: 0.3),
                          child: Icon(
                            Icons.event,
                            color: Color(event.color),
                            size: 18,
                          ),
                        ),
                        title: Text(event.title),
                        subtitle: Text(
                          event.time != null && event.time!.isNotEmpty
                              ? '${event.time} · ${event.body.isEmpty ? 'Событие' : event.body}'
                              : (event.body.isEmpty ? 'Событие' : event.body),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'delete') {
                              ref
                                  .read(calendarRepositoryProvider)
                                  .deleteEvent(event.id);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Удалить'),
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

  Future<void> _addEvent() async {
    final title = TextEditingController();
    final body = TextEditingController();
    final time = TextEditingController();
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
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
              Text('Новое событие', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: title,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: time,
                      decoration: const InputDecoration(
                        labelText: 'Время (необязательно)',
                        hintText: '14:00',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: body,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Описание (необязательно)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (title.text.trim().isEmpty) return;
                    await ref.read(calendarRepositoryProvider).addEvent(
                          title: title.text.trim(),
                          date: _selected,
                          body: body.text.trim(),
                          time: time.text.trim().isEmpty
                              ? null
                              : time.text.trim(),
                        );
                    if (context.mounted) Navigator.of(context).pop(true);
                  },
                  child: const Text('Сохранить'),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (created == true) setState(() {});
  }
}
