import 'package:flutter/material.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/core/notifications/reminder_entries.dart';
import 'package:life_tracker/core/notifications/reminder_options.dart';

/// Список напоминаний записи: «за N минут» или «в точное время».
/// Используется в формах события и задачи.
class ReminderListEditor extends StatelessWidget {
  const ReminderListEditor({
    super.key,
    required this.entries,
    required this.onChanged,
    this.enabled = true,
  });

  final List<ReminderEntry> entries;
  final ValueChanged<List<ReminderEntry>> onChanged;
  final bool enabled;

  static const _presetMinutes = [0, 5, 15, 30, 60, 1440];
  static const _customMinutes = -3;
  static const _exactTime = -4;

  void _replaceAt(int index, ReminderEntry entry) {
    onChanged([
      for (var i = 0; i < entries.length; i++) i == index ? entry : entries[i],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _ReminderRow(
            entry: entries[i],
            enabled: enabled,
            onChanged: (entry) => _replaceAt(i, entry),
            onRemoved: () => onChanged([
              for (var j = 0; j < entries.length; j++)
                if (j != i) entries[j],
            ]),
          ),
        ],
        if (entries.isEmpty)
          Text(
            l10n.remindEmpty,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: PopupMenuButton<int>(
            tooltip: l10n.remindAdd,
            enabled: enabled,
            onSelected: (value) => onChanged([
              ...entries,
              value == _exactTime
                  ? ReminderEntry(time: '09:00')
                  : value == _customMinutes
                  ? ReminderEntry(minutesBefore: 30)
                  : ReminderEntry(minutesBefore: value),
            ]),
            itemBuilder: (context) => [
              for (final value in _presetMinutes)
                PopupMenuItem(
                  value: value,
                  child: Text(reminderOffsetLabel(context, value)),
                ),
              PopupMenuItem(
                value: _customMinutes,
                child: Text(l10n.remindCustom),
              ),
              PopupMenuItem(
                value: _exactTime,
                child: Text(l10n.remindExactTime),
              ),
            ],
            child: InputChip(
              avatar: const Icon(Icons.add_alarm_outlined, size: 17),
              label: Text(l10n.remindAdd),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.entry,
    required this.enabled,
    required this.onChanged,
    required this.onRemoved,
  });

  final ReminderEntry entry;
  final bool enabled;
  final ValueChanged<ReminderEntry> onChanged;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isOffset = entry.isOffset;
    final isPreset =
        isOffset &&
        ReminderListEditor._presetMinutes.contains(entry.minutesBefore);
    final value = isPreset
        ? entry.minutesBefore
        : !isOffset
        ? ReminderListEditor._exactTime
        : ReminderListEditor._customMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: value,
                decoration: InputDecoration(
                  labelText: l10n.remindLabel,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final preset in ReminderListEditor._presetMinutes)
                    DropdownMenuItem(
                      value: preset,
                      child: Text(reminderOffsetLabel(context, preset)),
                    ),
                  DropdownMenuItem(
                    value: ReminderListEditor._customMinutes,
                    child: Text(l10n.remindCustom),
                  ),
                  DropdownMenuItem(
                    value: ReminderListEditor._exactTime,
                    child: Text(l10n.remindExactTime),
                  ),
                ],
                onChanged: enabled
                    ? (selected) {
                        if (selected == null) return;
                        if (selected == ReminderListEditor._exactTime) {
                          final time = parseTimeText(entry.time);
                          onChanged(
                            ReminderEntry(
                              time: entry.time ??
                                  formatTimeText(time?.$1 ?? 9, time?.$2 ?? 0),
                            ),
                          );
                          return;
                        }
                        onChanged(
                          ReminderEntry(
                            minutesBefore: selected ==
                                    ReminderListEditor._customMinutes
                                ? (entry.minutesBefore ?? 30)
                                : selected,
                          ),
                        );
                      }
                    : null,
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: l10n.remindDelete,
              onPressed: enabled ? onRemoved : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        if (value == ReminderListEditor._customMinutes)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextFormField(
              initialValue: '${entry.minutesBefore ?? 30}',
              enabled: enabled,
              keyboardType: TextInputType.number,
              onChanged: (text) {
                final minutes = int.tryParse(text.trim());
                if (minutes == null || minutes < 0) return;
                onChanged(ReminderEntry(minutesBefore: minutes.clamp(0, 10080)));
              },
              decoration: InputDecoration(
                labelText: l10n.remindCustomMinutesLabel,
                suffixText: l10n.remindMinutesSuffix,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        if (value == ReminderListEditor._exactTime)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ActionChip(
              avatar: const Icon(Icons.schedule_outlined, size: 17),
              label: Text(
                entry.time == null
                    ? l10n.remindExactTime
                    : formatTimeText(
                        parseTimeText(entry.time)?.$1 ?? 9,
                        parseTimeText(entry.time)?.$2 ?? 0,
                      ),
              ),
              onPressed: enabled ? () => _pickTime(context) : null,
            ),
          ),
      ],
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final current = parseTimeText(entry.time);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current?.$1 ?? 9,
        minute: current?.$2 ?? 0,
      ),
    );
    if (picked == null) return;
    onChanged(ReminderEntry(time: formatTimeText(picked.hour, picked.minute)));
  }
}
