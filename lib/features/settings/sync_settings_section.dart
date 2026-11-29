import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/features/sync/sync_controller.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/l10n/app_localizations.dart';

class SyncSettingsSection extends ConsumerStatefulWidget {
  const SyncSettingsSection({super.key});

  @override
  ConsumerState<SyncSettingsSection> createState() =>
      _SyncSettingsSectionState();
}

class _SyncSettingsSectionState extends ConsumerState<SyncSettingsSection> {
  late final TextEditingController _urlController;
  late final TextEditingController _tokenController;
  late int _intervalMinutes;
  late bool _autoOnStart;
  bool _obscureToken = true;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(syncSettingsProvider);
    _urlController = TextEditingController(text: settings.baseUrl);
    _tokenController = TextEditingController(text: settings.token);
    _intervalMinutes = settings.intervalMinutes;
    _autoOnStart = settings.autoOnStart;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(syncSettingsProvider.notifier)
        .save(
          SyncSettings(
            baseUrl: _urlController.text,
            token: _tokenController.text,
            autoOnStart: _autoOnStart,
            intervalMinutes: _intervalMinutes,
          ),
        );
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.syncSaved)));
    ref.read(syncControllerProvider.notifier).syncNow();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sync = ref.watch(syncControllerProvider);
    final isRunning = sync.phase == SyncPhase.running;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.settingsSync, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _urlController,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: l10n.syncServerLabel,
            hintText: 'http://100.91.133.84:8787',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tokenController,
          obscureText: _obscureToken,
          decoration: InputDecoration(
            labelText: l10n.syncTokenLabel,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureToken
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _obscureToken = !_obscureToken),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.syncIntervalLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(l10n.syncManual)),
            ButtonSegment(value: 5, label: Text(l10n.syncMin5)),
            ButtonSegment(value: 15, label: Text(l10n.syncMin15)),
            ButtonSegment(value: 60, label: Text(l10n.syncHour1)),
          ],
          selected: {_intervalMinutes},
          onSelectionChanged: (selection) =>
              setState(() => _intervalMinutes = selection.first),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.syncOnStart),
          value: _autoOnStart,
          onChanged: (value) => setState(() => _autoOnStart = value),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton(onPressed: _save, child: Text(l10n.save)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isRunning
                    ? null
                    : () => ref.read(syncControllerProvider.notifier).syncNow(),
                icon: const Icon(Icons.sync),
                label: Text(l10n.syncNow),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: isRunning
                ? null
                : () => ref
                      .read(syncControllerProvider.notifier)
                      .syncNow(fullResync: true),
            icon: const Icon(Icons.cloud_sync_outlined),
            label: Text(l10n.syncFull),
          ),
        ),
        Text(l10n.syncFullHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        Text(_statusText(l10n, sync, locale), style: theme.textTheme.bodySmall),
      ],
    );
  }
}

String _statusText(AppLocalizations l10n, SyncState sync, String locale) {
  return switch (sync.phase) {
    SyncPhase.running => l10n.syncRunning,
    SyncPhase.error => _errorText(l10n, sync.error ?? SyncErrorCode.unknown),
    SyncPhase.ok => _okText(l10n, sync, locale),
    SyncPhase.idle =>
      sync.lastSyncAt == null ? l10n.syncIdle : _okText(l10n, sync, locale),
  };
}

String _okText(AppLocalizations l10n, SyncState sync, String locale) {
  final time = DateFormat.Hm(locale).format(sync.lastSyncAt!);
  return l10n.syncOk(time, sync.sent, sync.received);
}

String _errorText(AppLocalizations l10n, SyncErrorCode code) {
  return switch (code) {
    SyncErrorCode.notConfigured => l10n.syncErrorNotConfigured,
    SyncErrorCode.badUrl => l10n.syncErrorBadUrl,
    SyncErrorCode.network => l10n.syncErrorNetwork,
    SyncErrorCode.unauthorized => l10n.syncErrorUnauthorized,
    SyncErrorCode.server => l10n.syncErrorServer,
    SyncErrorCode.unknown => l10n.syncErrorUnknown,
  };
}

String syncErrorText(AppLocalizations l10n, SyncErrorCode code) =>
    _errorText(l10n, code);
