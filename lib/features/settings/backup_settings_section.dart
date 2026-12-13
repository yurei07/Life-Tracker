import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/features/backup/backup_service.dart';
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

  static String _two(int value) => value.toString().padLeft(2, '0');
}
