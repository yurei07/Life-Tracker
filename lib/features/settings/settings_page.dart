import 'package:life_tracker/core/notifications/home_widget_service.dart';
import 'package:life_tracker/core/notifications/reminder_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/core/theme/app_palette.dart';
import 'package:life_tracker/core/theme/custom_theme.dart';
import 'package:life_tracker/features/settings/backup_settings_section.dart';
import 'package:life_tracker/features/settings/sync_settings_section.dart';
import 'package:life_tracker/core/notifications/reminder_scheduler.dart';
import 'package:life_tracker/core/notifications/notification_service.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final paletteId = ref.watch(paletteIdProvider);
    final locale = ref.watch(localeProvider);
    final custom = ref.watch(customThemeProvider);
    final savedPalettes = ref.watch(savedPalettesProvider);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.settingsTheme, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(l10n.themeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(l10n.themeLight),
              ),
              ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
            ],
            selected: {themeMode},
            onSelectionChanged: (selection) =>
                ref.read(themeModeProvider.notifier).setMode(selection.first),
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n.settingsCustomization,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.settingsCustomizationHint,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsCustomPalette),
            subtitle: Text(context.l10n.settingsUseCustomColors),
            value: custom.useCustom,
            onChanged: (v) => ref
                .read(customThemeProvider.notifier)
                .save(custom.copyWith(useCustom: v)),
          ),
          if (custom.useCustom) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.settingsColors,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ColorPick(
                  label: context.l10n.colorPrimary,
                  color: custom.primary,
                  onPick: (c) => ref
                      .read(customThemeProvider.notifier)
                      .save(custom.copyWith(primary: c)),
                ),
                _ColorPick(
                  label: context.l10n.colorSecondary,
                  color: custom.secondary,
                  onPick: (c) => ref
                      .read(customThemeProvider.notifier)
                      .save(custom.copyWith(secondary: c)),
                ),
                _ColorPick(
                  label: context.l10n.colorTertiary,
                  color: custom.tertiary,
                  onPick: (c) => ref
                      .read(customThemeProvider.notifier)
                      .save(custom.copyWith(tertiary: c)),
                ),
                _ColorPick(
                  label: context.l10n.colorBackground,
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
              label: Text(context.l10n.settingsResetPalette),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.settingsMyPalettes,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              TextButton.icon(
                onPressed: () => _saveCurrentPalette(context, ref, custom),
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(context.l10n.settingsSavePalette),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (savedPalettes.isEmpty)
            Text(
              context.l10n.settingsPalettesEmpty,
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final palette in savedPalettes)
                  InputChip(
                    avatar: CircleAvatar(
                      backgroundColor: palette.config.primary,
                    ),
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
          Text(context.l10n.settingsFont, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: custom.fontFamily,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              DropdownMenuItem(value: 'Inter', child: Text('Inter')),
              DropdownMenuItem(value: 'Nunito', child: Text('Nunito')),
              DropdownMenuItem(value: 'Montserrat', child: Text('Montserrat')),
              DropdownMenuItem(value: 'Quicksand', child: Text('Quicksand')),
              DropdownMenuItem(
                value: 'system',
                child: Text(context.l10n.settingsFontSystem),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              ref
                  .read(customThemeProvider.notifier)
                  .save(custom.copyWith(fontFamily: v));
            },
          ),
          const SizedBox(height: 24),
          Text(l10n.settingsPalette, style: theme.textTheme.titleMedium),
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
          const SizedBox(height: 24),
          Text(l10n.settingsDayTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.settingsDayEndHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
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
              ref
                  .read(dayEndShiftProvider.notifier)
                  .setMinutes(minutes);
            },
          ),
          const SizedBox(height: 24),
          Text(
            l10n.habitsFreezeLimit,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.habitsFreezeLimitHint,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              for (final limit in [1, 2, 3])
                ButtonSegment(value: limit, label: Text('$limit')),
            ],
            selected: {ref.watch(freezeLimitProvider)},
            onSelectionChanged: (selection) => ref
                .read(freezeLimitProvider.notifier)
                .setLimit(selection.first),
          ),
          const SizedBox(height: 24),
          const SyncSettingsSection(),
          const SizedBox(height: 24),
          const BackupSettingsSection(),
          const SizedBox(height: 24),
          const _ReminderSection(),
          const SizedBox(height: 24),
          Text(l10n.settingsWidgetTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.settingsWidgetHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => ref.read(homeWidgetSyncProvider).update(),
              icon: const Icon(Icons.widgets_outlined),
              label: Text(l10n.settingsWidgetRefresh),
            ),
          ),
          const SizedBox(height: 24),
          Text(l10n.settingsLanguage, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ru', label: Text('Русский')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {locale.languageCode},
            onSelectionChanged: (selection) => ref
                .read(localeProvider.notifier)
                .setLocale(Locale(selection.first)),
          ),
          const SizedBox(height: 24),
          Text('${l10n.settingsVersion}: 0.8.0'),
        ],
      ),
    );
  }

  static String _dayEndLabel(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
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
            border: OutlineInputBorder(),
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

class _ReminderSection extends ConsumerWidget {
  const _ReminderSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(reminderSettingsProvider);
    final notifier = ref.read(reminderSettingsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.settingsNotifications,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.settingsRemindersTitle),
          subtitle: Text(context.l10n.settingsRemindersSubtitle),
          value: settings.enabled,
          onChanged: (v) async {
            await notifier.save(settings.copyWith(enabled: v));
            await ref.read(reminderSchedulerProvider).reschedule();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.settingsWeeklyReport),
          subtitle: Text(context.l10n.settingsWeeklyReportHint),
          value: settings.weeklyReport,
          onChanged: settings.enabled
              ? (v) async {
                  await notifier.save(settings.copyWith(weeklyReport: v));
                  await ref.read(reminderSchedulerProvider).reschedule();
                }
              : null,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.remindMorningTime),
          trailing: Text(
            TimeOfDay(
              hour: settings.morningHour,
              minute: settings.morningMinute,
            ).format(context),
          ),
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(
                hour: settings.morningHour,
                minute: settings.morningMinute,
              ),
            );
            if (picked == null) return;
            await notifier.save(
              settings.copyWith(
                morningHour: picked.hour,
                morningMinute: picked.minute,
              ),
            );
            await ref.read(reminderSchedulerProvider).reschedule();
          },
        ),
        const SizedBox(height: 8),
        Text(context.l10n.remindWeekdays, style: theme.textTheme.labelLarge),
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
          title: Text(context.l10n.remindEventOffset),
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
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    ref.read(reminderSchedulerProvider).reschedule(),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(context.l10n.settingsCheckReminders),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
