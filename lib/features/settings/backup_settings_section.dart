import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/backup/backup_service.dart';
import 'package:life_tracker/features/backup/csv_export.dart';
import 'package:life_tracker/features/checkin/application/day_entry_providers.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/history/domain/history_logic.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Секция «Данные»: полная резервная копия в JSON.
/// Экспорт — сохранение файла (на телефоне — через системный шарер),
/// импорт — слияние по правилу last-write-wins, как при синхронизации.
class BackupSettingsSection extends ConsumerWidget {
  const BackupSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.settingsDataTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(l10n.settingsDataHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _export(context, ref),
          icon: const Icon(Icons.file_download_outlined),
          label: Text(l10n.backupExport),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _import(context, ref),
          icon: const Icon(Icons.file_upload_outlined),
          label: Text(l10n.backupImport),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _exportCsv(context, ref),
          icon: const Icon(Icons.table_view_outlined),
          label: Text(l10n.backupExportCsv),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await ref.read(backupServiceProvider).export();
      final encoded = const JsonEncoder.withIndent('  ').convert(data);
      final now = DateTime.now();
      final name = 'life-tracker-backup-'
          '${now.year}${_two(now.month)}${_two(now.day)}-'
          '${_two(now.hour)}${_two(now.minute)}.json';
      if (Platform.isAndroid || Platform.isIOS) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$name');
        await file.writeAsString(encoded, flush: true);
        await SharePlus.instance.share(
          ShareParams(
            title: 'Life Tracker',
            files: [XFile(file.path)],
          ),
        );
      } else {
        final location = await getSaveLocation(suggestedName: name);
        if (location == null) return; // Пользователь отменил диалог.
        await File(location.path).writeAsString(encoded, flush: true);
      }
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExported)),
      );
    } catch (error, stack) {
      debugPrint('backup export failed: $error\n$stack');
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExportFailed)),
      );
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final picked = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(label: 'Life Tracker', extensions: const ['json']),
      ],
    );
    if (picked == null) return;
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(await picked.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const BackupException(BackupErrorCode.notBackup);
      }
      data = decoded;
    } on FormatException {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupInvalidFile)),
      );
      return;
    } on BackupException {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupInvalidFile)),
      );
      return;
    }
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.backupImportTitle),
        content: Text(l10n.backupImportHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.backupImport),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final result = await ref.read(backupServiceProvider).import(data);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupImported(result.applied))),
      );
    } on BackupException {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupInvalidFile)),
      );
    } catch (error, stack) {
      debugPrint('backup import failed: $error\n$stack');
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupImportFailed)),
      );
    }
  }

  /// Табличная сводка по дням (план/настроение/сон) в CSV.
  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final habits = ref.read(habitsStreamProvider).value ?? const [];
      final logs = ref.read(habitLogsStreamProvider).value ?? const [];
      final tasks = ref.read(tasksStreamProvider).value ?? const [];
      final notes = ref.read(notesStreamProvider).value ?? const [];
      final goals = ref.read(goalsStreamProvider).value ?? const [];
      final entries =
          ref.read(dayEntriesStreamProvider).value ?? const <DayEntry>[];
      final today = ref.read(todayProvider);

      final entryByDay = {for (final entry in entries) entry.day: entry};
      final rows = <CsvDayRow>[];
      for (var i = 364; i >= 0; i--) {
        final day = addDays(today, -i);
        final key = dayKey(day);
        final summary = buildDaySummary(
          day: day,
          habits: habits,
          logs: logs,
          tasks: tasks,
          notes: notes,
          goals: goals,
        );
        final entry = entryByDay[key];
        final hasActivity =
            summary.planTotal > 0 ||
            summary.doneTasks.isNotEmpty ||
            entry?.mood != null;
        if (!hasActivity) continue;
        rows.add(
          CsvDayRow(
            day: key,
            habitsDone: summary.habitsDone,
            habitsDue: summary.habitsDue,
            tasksDone: summary.doneTasks.length,
            mood: entry?.mood,
            energy: entry?.energy,
            sleepHours: entry?.sleepHours,
          ),
        );
      }
      final csv = buildCsvSummary(rows);

      final now = DateTime.now();
      final name = 'life-tracker-summary-'
          '${now.year}${_two(now.month)}${_two(now.day)}.csv';
      if (Platform.isAndroid || Platform.isIOS) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$name');
        await file.writeAsString(csv, flush: true);
        await SharePlus.instance.share(
          ShareParams(title: 'Life Tracker', files: [XFile(file.path)]),
        );
      } else {
        final location = await getSaveLocation(suggestedName: name);
        if (location == null) return; // Пользователь отменил диалог.
        await File(location.path).writeAsString(csv, flush: true);
      }
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExported)),
      );
    } catch (error, stack) {
      debugPrint('csv export failed: $error\n$stack');
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExportFailed)),
      );
    }
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
