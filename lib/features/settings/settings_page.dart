import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/core/notifications/home_widget_service.dart';
import 'package:life_tracker/core/notifications/notification_ids.dart';
import 'package:life_tracker/core/notifications/notification_service.dart';
import 'package:life_tracker/core/notifications/notification_settings_link.dart';
import 'package:life_tracker/core/notifications/reminder_options.dart';
import 'package:life_tracker/core/notifications/reminder_scheduler.dart';
import 'package:life_tracker/core/theme/app_palette.dart';
import 'package:life_tracker/core/theme/custom_theme.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/settings/backup_settings_section.dart';
import 'package:life_tracker/features/settings/data/data_wipe.dart';
import 'package:life_tracker/features/settings/sync_settings_section.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _SectionCard(
            icon: Icons.today_outlined,
            title: l10n.settingsSectionDay,
            children: const [_DayAndProgressSection()],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.notifications_outlined,
            title: l10n.settingsNotifications,
            children: const [_ReminderSection()],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.palette_outlined,
            title: l10n.settingsSectionAppearance,
            children: const [_AppearanceSection()],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.sync_outlined,
            title: l10n.settingsSectionSync,
            children: const [SyncSettingsSection()],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.save_outlined,
            title: l10n.settingsSectionData,
            children: const [BackupSettingsSection(), _ResetDataSection()],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.widgets_outlined,
            title: l10n.settingsWidgetTitle,
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => ref.read(homeWidgetSyncProvider).update(),
                icon: const Icon(Icons.refresh),
                label: Text(l10n.settingsWidgetRefresh),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.language,
            title: l10n.settingsLanguage,
            child: Consumer(
              builder: (context, ref, _) {
                final locale = ref.watch(localeProvider);
                return SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'ru', label: Text('Русский')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {locale.languageCode},
                  onSelectionChanged: (selection) => ref
                      .read(localeProvider.notifier)
                      .setLocale(Locale(selection.first)),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.info_outline,
            title: l10n.settingsSectionAbout,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${l10n.settingsVersion}: 0.10.0'),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse('https://github.com/yurei07/Life-Tracker'),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(l10n.settingsGitHub),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Заголовок раздела настроек с иконкой. Либо [child], либо [children].
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    this.child,
    this.children = const [],
  });

  final IconData icon;
  final String title;
  final Widget? child;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ?child,
            ...children,
          ],
        ),
      ),
    );
  }
}

/// «День и прогресс»: логический день, привычки в прогрессе,
/// лимит главного фокуса и заморозки.
class _DayAndProgressSection extends ConsumerWidget {
  const _DayAndProgressSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final includeHabits = ref.watch(includeHabitsInDayProgressProvider);
    final focusLimit = ref.watch(focusLimitProvider);
    final freezeLimit = ref.watch(freezeLimitProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          initialValue: ref.watch(dayEndShiftProvider),
          decoration: InputDecoration(
            labelText: l10n.settingsDayEndTitle,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final minutes in [0, 60, 120, 180, 240, 300])
              DropdownMenuItem(
                value: minutes,
                child: Text(_dayEndLabel(minutes)),
              ),
          ],
          onChanged: (minutes) {
            if (minutes == null) return;
            ref.read(dayEndShiftProvider.notifier).setMinutes(minutes);
          },
        ),
        const SizedBox(height: 4),
        Text(l10n.settingsDayEndHint, style: theme.textTheme.bodySmall),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsIncludeHabits),
          subtitle: Text(l10n.settingsIncludeHabitsHint),
          value: includeHabits,
          onChanged: (v) =>
              ref.read(includeHabitsInDayProgressProvider.notifier)
                  .setIncluded(v),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsFocusLimit),
          subtitle: Text(l10n.settingsFocusLimitHint),
          trailing: DropdownButton<int>(
            value: focusLimit,
            underline: const SizedBox.shrink(),
            items: [
              const DropdownMenuItem(
                value: 0,
                child: Text('∞'),
              ),
              for (final value in [3, 4, 5, 6, 8, 10, 12])
                DropdownMenuItem(value: value, child: Text('$value')),
            ],
            onChanged: (value) {
              if (value == null) return;
              ref.read(focusLimitProvider.notifier).setLimit(value);
            },
          ),
        ),
        Text(l10n.habitsFreezeLimit, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(l10n.habitsFreezeLimitHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: [
            for (final limit in [1, 2, 3])
              ButtonSegment(value: limit, label: Text('$limit')),
          ],
          selected: {freezeLimit},
          onSelectionChanged: (selection) => ref
              .read(freezeLimitProvider.notifier)
              .setLimit(selection.first),
        ),
      ],
    );
  }

  static String _dayEndLabel(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

/// «Уведомления»: общий тумблер, разрешение Android, чек-ин утро/вечер,
/// тихие часы, дни недели, недельный отчёт и тестовое уведомление.
class _ReminderSection extends ConsumerStatefulWidget {
  const _ReminderSection();

  @override
  ConsumerState<_ReminderSection> createState() => _ReminderSectionState();
}

class _ReminderSectionState extends ConsumerState<_ReminderSection> {
  bool? _permissionGranted;

  Future<void> _checkPermission() async {
    final granted =
        await ref.read(notificationsProvider).requestPermissions();
    if (mounted) setState(() => _permissionGranted = granted);
  }

  Future<void> _pickTime({
    required int minutesOfDay,
    required ValueChanged<TimeOfDay> onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: minutesOfDay ~/ 60,
        minute: minutesOfDay % 60,
      ),
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(reminderSettingsProvider);
    final notifier = ref.read(reminderSettingsProvider.notifier);

    String timeText(int minutesOfDay) {
      final time = TimeOfDay(
        hour: minutesOfDay ~/ 60,
        minute: minutesOfDay % 60,
      );
      return time.format(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsRemindersTitle),
          subtitle: Text(l10n.settingsRemindersSubtitle),
          value: settings.enabled,
          onChanged: (v) async {
            await notifier.save(settings.copyWith(enabled: v));
            await ref.read(reminderSchedulerProvider).reschedule();
          },
        ),
        if (settings.enabled) ...[
          // Разрешение Android: статус, запрос и системные настройки.
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              _permissionGranted == false
                  ? Icons.notifications_off_outlined
                  : Icons.notifications_active_outlined,
            ),
            title: Text(
              _permissionGranted == null
                  ? l10n.settingsPermUnknown
                  : _permissionGranted == true
                  ? l10n.settingsPermGranted
                  : l10n.settingsPermDenied,
              style: theme.textTheme.bodyMedium,
            ),
            subtitle: _permissionGranted == false
                ? Text(l10n.settingsPermHint)
                : null,
            trailing: Wrap(
              spacing: 8,
              children: [
                if (_permissionGranted == false)
                  TextButton(
                    onPressed: () => NotificationSettingsLink
                        .openNotificationSettings(),
                    child: Text(l10n.settingsPermOpen),
                  ),
                TextButton(
                  onPressed: _checkPermission,
                  child: Text(l10n.settingsPermRequest),
                ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.checkinMorning),
            subtitle: Text(timeText(settings.morningCheckinMinutes)),
            value: settings.morningCheckin,
            onChanged: (v) async {
              await notifier.save(settings.copyWith(morningCheckin: v));
              await ref.read(reminderSchedulerProvider).reschedule();
            },
          ),
          if (settings.morningCheckin)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.settingsTimeTitle),
              trailing: Text(timeText(settings.morningCheckinMinutes)),
              onTap: () => _pickTime(
                minutesOfDay: settings.morningCheckinMinutes,
                onPicked: (picked) async {
                  await notifier.save(
                    settings.copyWith(
                      morningCheckinMinutes:
                          picked.hour * 60 + picked.minute,
                    ),
                  );
                  await ref.read(reminderSchedulerProvider).reschedule();
                },
              ),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.checkinEvening),
            subtitle: Text(timeText(settings.eveningCheckinMinutes)),
            value: settings.eveningCheckin,
            onChanged: (v) async {
              await notifier.save(settings.copyWith(eveningCheckin: v));
              await ref.read(reminderSchedulerProvider).reschedule();
            },
          ),
          if (settings.eveningCheckin)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.settingsTimeTitle),
              trailing: Text(timeText(settings.eveningCheckinMinutes)),
              onTap: () => _pickTime(
                minutesOfDay: settings.eveningCheckinMinutes,
                onPicked: (picked) async {
                  await notifier.save(
                    settings.copyWith(
                      eveningCheckinMinutes:
                          picked.hour * 60 + picked.minute,
                    ),
                  );
                  await ref.read(reminderSchedulerProvider).reschedule();
                },
              ),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsQuietHours),
            subtitle: Text(
              '${timeText(settings.quietFromMinutes)} – '
              '${timeText(settings.quietToMinutes)}',
            ),
            value: settings.quietEnabled,
            onChanged: (v) async {
              await notifier.save(settings.copyWith(quietEnabled: v));
              await ref.read(reminderSchedulerProvider).reschedule();
            },
          ),
          if (settings.quietEnabled)
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingsQuietFrom),
                    trailing: Text(timeText(settings.quietFromMinutes)),
                    onTap: () => _pickTime(
                      minutesOfDay: settings.quietFromMinutes,
                      onPicked: (picked) async {
                        await notifier.save(
                          settings.copyWith(
                            quietFromMinutes:
                                picked.hour * 60 + picked.minute,
                          ),
                        );
                        await ref
                            .read(reminderSchedulerProvider)
                            .reschedule();
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingsQuietTo),
                    trailing: Text(timeText(settings.quietToMinutes)),
                    onTap: () => _pickTime(
                      minutesOfDay: settings.quietToMinutes,
                      onPicked: (picked) async {
                        await notifier.save(
                          settings.copyWith(
                            quietToMinutes: picked.hour * 60 + picked.minute,
                          ),
                        );
                        await ref
                            .read(reminderSchedulerProvider)
                            .reschedule();
                      },
                    ),
                  ),
                ),
              ],
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsWeeklyReport),
            subtitle: Text(l10n.settingsWeeklyReportHint),
            value: settings.weeklyReport,
            onChanged: (v) async {
              await notifier.save(settings.copyWith(weeklyReport: v));
              await ref.read(reminderSchedulerProvider).reschedule();
            },
          ),
          Text(l10n.remindWeekdays, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var day = 1; day <= 7; day++)
                FilterChip(
                  label: Text(weekdayShortLabel(context, day)),
                  selected: ((settings.weekdays >> (day - 1)) & 1) == 1,
                  onSelected: (selected) async {
                    final bit = 1 << (day - 1);
                    await notifier.save(
                      settings.copyWith(
                        weekdays: selected
                            ? settings.weekdays | bit
                            : settings.weekdays & ~bit,
                      ),
                    );
                    await ref.read(reminderSchedulerProvider).reschedule();
                  },
                ),
            ],
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.remindEventOffset),
            trailing: DropdownButton<int>(
              value: settings.eventDefaultMinutes,
              underline: const SizedBox.shrink(),
              items: [
                for (final minutes in reminderOffsets)
                  DropdownMenuItem(
                    value: minutes,
                    child: Text(reminderOffsetLabel(context, minutes)),
                  ),
              ],
              onChanged: (value) async {
                if (value == null) return;
                await notifier.save(
                  settings.copyWith(eventDefaultMinutes: value),
                );
                await ref.read(reminderSchedulerProvider).reschedule();
              },
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  // l10n читаем синхронно, до первого await.
                  final l = context.l10n;
                  await _checkPermission();
                  if (!mounted) return;
                  final id = await NotificationIdRegistry(
                    PrefsSyncStateStore(ref.read(sharedPreferencesProvider)),
                  ).allocate('test', 'manual', 1);
                  if (!mounted) return;
                  await ref.read(notificationsProvider).showNow(
                        id: id,
                        title: l.testNotificationTitle,
                        body: l.testNotificationBody,
                      );
                },
                icon: const Icon(Icons.notifications),
                label: Text(l10n.settingsTestNotification),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(reminderSchedulerProvider).reschedule(),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(l10n.settingsCheckReminders),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// «Внешний вид»: тема, компактность, палитры, свои цвета и шрифт.
class _AppearanceSection extends ConsumerWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final paletteId = ref.watch(paletteIdProvider);
    final custom = ref.watch(customThemeProvider);
    final savedPalettes = ref.watch(savedPalettesProvider);
    final isDark = theme.brightness == Brightness.dark;
    final compact = ref.watch(compactCardsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.system, label: Text(l10n.themeSystem)),
            ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight)),
            ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
          ],
          selected: {themeMode},
          onSelectionChanged: (selection) =>
              ref.read(themeModeProvider.notifier).setMode(selection.first),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsCompactCards),
          value: compact,
          onChanged: (v) =>
              ref.read(compactCardsProvider.notifier).setCompact(v),
        ),
        const SizedBox(height: 4),
        Text(l10n.settingsPalette, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(l10n.settingsPaletteHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final palette in appPalettes)
              _PaletteCard(
                name: palette.name,
                colors: isDark ? palette.dark : palette.light,
                selected: palette.id == paletteId && !custom.useCustom,
                onTap: () {
                  ref
                      .read(customThemeProvider.notifier)
                      .save(custom.copyWith(useCustom: false));
                  ref.read(paletteIdProvider.notifier).setPalette(palette.id);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.settingsCustomPalette),
          subtitle: Text(l10n.settingsUseCustomColors),
          value: custom.useCustom,
          onChanged: (v) => ref
              .read(customThemeProvider.notifier)
              .save(custom.copyWith(useCustom: v)),
        ),
        if (custom.useCustom) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _ColorPick(
                label: l10n.colorPrimary,
                color: custom.primary,
                onPick: (c) => ref
                    .read(customThemeProvider.notifier)
                    .save(custom.copyWith(primary: c)),
              ),
              _ColorPick(
                label: l10n.colorSecondary,
                color: custom.secondary,
                onPick: (c) => ref
                    .read(customThemeProvider.notifier)
                    .save(custom.copyWith(secondary: c)),
              ),
              _ColorPick(
                label: l10n.colorTertiary,
                color: custom.tertiary,
                onPick: (c) => ref
                    .read(customThemeProvider.notifier)
                    .save(custom.copyWith(tertiary: c)),
              ),
              _ColorPick(
                label: l10n.colorBackground,
                color: custom.background,
                onPick: (c) => ref
                    .read(customThemeProvider.notifier)
                    .save(custom.copyWith(background: c)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => ref.read(customThemeProvider.notifier).reset(),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.settingsResetPalette),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(l10n.settingsMyPalettes, style: theme.textTheme.labelLarge),
            ),
            TextButton.icon(
              onPressed: () => _saveCurrentPalette(context, ref, custom),
              icon: const Icon(Icons.bookmark_add_outlined, size: 18),
              label: Text(l10n.settingsSavePalette),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (savedPalettes.isEmpty)
          Text(l10n.settingsPalettesEmpty, style: theme.textTheme.bodySmall)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final palette in savedPalettes)
                InputChip(
                  avatar: CircleAvatar(backgroundColor: palette.config.primary),
                  label: Text(palette.name),
                  onPressed: () => ref
                      .read(customThemeProvider.notifier)
                      .save(palette.config.copyWith(useCustom: true)),
                  onDeleted: () => ref
                      .read(savedPalettesProvider.notifier)
                      .remove(palette.id),
                ),
            ],
          ),
        const SizedBox(height: 16),
        Text(l10n.settingsFont, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: custom.fontFamily,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem(value: 'Inter', child: Text('Inter')),
            const DropdownMenuItem(value: 'Nunito', child: Text('Nunito')),
            const DropdownMenuItem(
              value: 'Montserrat',
              child: Text('Montserrat'),
            ),
            const DropdownMenuItem(value: 'Quicksand', child: Text('Quicksand')),
            DropdownMenuItem(
              value: 'system',
              child: Text(l10n.settingsFontSystem),
            ),
          ],
          onChanged: (v) {
            if (v == null) return;
            ref
                .read(customThemeProvider.notifier)
                .save(custom.copyWith(fontFamily: v));
          },
        ),
      ],
    );
  }

  Future<void> _saveCurrentPalette(
    BuildContext context,
    WidgetRef ref,
    CustomThemeConfig custom,
  ) async {
    final name = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.settingsSavePalette),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.l10n.settingsPaletteName,
            hintText: context.l10n.settingsPaletteNameHint,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(name.text.trim()),
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
    name.dispose();
    if (value == null || value.isEmpty) return;
    await ref.read(savedPalettesProvider.notifier).add(value, custom);
  }
}

/// «Сброс данных» с двойным подтверждением: мягко удаляет все записи,
/// синхронизация разнесёт удаление на другие устройства.
class _ResetDataSection extends ConsumerWidget {
  const _ResetDataSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 12),
        Text(l10n.settingsResetData, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(
          l10n.settingsResetDataHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => _confirm(context, ref),
          icon: const Icon(Icons.delete_forever_outlined),
          label: Text(l10n.settingsResetData),
        ),
      ],
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final first = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsResetData),
        content: Text(l10n.settingsResetConfirm1),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsResetData),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;
    final second = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsResetData),
        content: Text(l10n.settingsResetConfirm2),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsResetData),
          ),
        ],
      ),
    );
    if (second != true) return;
    final removed = await wipeAllData(ref.read(appDatabaseProvider));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settingsResetDone(removed))),
    );
  }
}

class _ColorPick extends StatelessWidget {
  const _ColorPick({
    required this.label,
    required this.color,
    required this.onPick,
  });

  final String label;
  final Color color;
  final ValueChanged<Color> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = <Color>[
      const Color(0xFF8B7BFF),
      const Color(0xFF7C9BFF),
      const Color(0xFF4D9BFF),
      const Color(0xFF22D3EE),
      const Color(0xFF34D399),
      const Color(0xFFA3E635),
      const Color(0xFFF59E0B),
      const Color(0xFFF43F5E),
      const Color(0xFFEC4899),
      const Color(0xFFA78BFA),
      const Color(0xFF9CA3AF),
      const Color(0xFF0EA5E9),
    ];
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final picked = await showDialog<Color>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(context.l10n.settingsPickColor(label)),
                content: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in colors)
                      InkWell(
                        onTap: () => Navigator.of(context).pop(c),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
            if (picked != null) onPick(picked);
          },
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _PaletteCard extends StatelessWidget {
  const _PaletteCard({
    required this.name,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final PaletteColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colors.primary : colors.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check, size: 18, color: colors.primary),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _dot(colors.primary),
                _dot(colors.secondary),
                _dot(colors.tertiary),
                _dot(colors.error),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 18,
      height: 18,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
