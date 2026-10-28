import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/media/media_client.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/l10n/app_localizations.dart';
import 'package:uuid/uuid.dart';

const _imageTypes = XTypeGroup(
  label: 'images',
  extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
  mimeTypes: ['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
);

class NoteEditorPage extends ConsumerStatefulWidget {
  const NoteEditorPage({super.key, this.note});

  final Note? note;

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  Uint8List? _photoBytes;
  String _photoMime = 'image/jpeg';
  late String? _photoId;
  bool _removePhoto = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _title = TextEditingController(text: note?.title ?? '');
    _body = TextEditingController(text: note?.body ?? '');
    _photoId = note?.photoId;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await openFile(acceptedTypeGroups: const [_imageTypes]);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      _photoMime = _mimeFor(file.name);
      _removePhoto = false;
    });
  }

  void _removeSelectedPhoto() {
    setState(() {
      _photoBytes = null;
      _removePhoto = _photoId != null;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    final l10n = context.l10n;
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty && body.isEmpty) {
      _showMessage(l10n.noteEmptyError);
      return;
    }

    setState(() => _busy = true);
    var photoId = _removePhoto ? null : _photoId;
    final bytes = _photoBytes;

    if (bytes != null) {
      final settings = ref.read(syncSettingsProvider);
      if (!settings.isConfigured) {
        final keep = await _saveWithoutPhoto(l10n.notePhotoNeedsSync);
        if (keep != true) {
          setState(() => _busy = false);
          return;
        }
        photoId = null;
      } else {
        final newId = _photoId ?? const Uuid().v4();
        try {
          await ref
              .read(mediaClientProvider)
              .upload(id: newId, bytes: bytes, mimeType: _photoMime);
          photoId = newId;
        } on SyncException catch (error) {
          final keep = await _saveWithoutPhoto(
            l10n.notePhotoUploadFailed(_syncErrorText(l10n, error.code)),
          );
          if (keep != true) {
            setState(() => _busy = false);
            return;
          }
          photoId = null;
        } catch (_) {
          final keep = await _saveWithoutPhoto(
            l10n.notePhotoUploadFailed(l10n.syncErrorUnknown),
          );
          if (keep != true) {
            setState(() => _busy = false);
            return;
          }
          photoId = null;
        }
      }
    }

    final repo = ref.read(noteRepositoryProvider);
    final note = widget.note;
    if (note == null) {
      await repo.addNote(title: title, body: body, photoId: photoId);
    } else {
      await repo.updateNote(
        note.id,
        title: title,
        body: body,
        photoId: photoId,
      );
    }

    if (_removePhoto && _photoId != null) {
      try {
        await ref.read(mediaClientProvider).delete(_photoId!);
      } catch (_) {
        // Файл можно почистить позже, заметка уже обновлена.
      }
    }

    if (!mounted) return;
    _showMessage(context.l10n.noteSaved);
    Navigator.of(context).pop();
  }

  Future<bool?> _saveWithoutPhoto(String message) {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.noteSaveWithoutPhoto),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _syncErrorText(AppLocalizations l10n, SyncErrorCode code) {
    return switch (code) {
      SyncErrorCode.notConfigured => l10n.syncErrorNotConfigured,
      SyncErrorCode.badUrl => l10n.syncErrorBadUrl,
      SyncErrorCode.network => l10n.syncErrorNetwork,
      SyncErrorCode.unauthorized => l10n.syncErrorUnauthorized,
      SyncErrorCode.server => l10n.syncErrorServer,
      SyncErrorCode.unknown => l10n.syncErrorUnknown,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasPhoto = _photoBytes != null || (_photoId != null && !_removePhoto);
    final isNew = widget.note == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.noteNewTitle : l10n.noteEditTitle),
        actions: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.save),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          InkWell(
            onTap: _busy ? null : _pickPhoto,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_photoBytes != null)
                    Image.memory(_photoBytes!, fit: BoxFit.cover)
                  else if (_photoId != null && !_removePhoto)
                    NotePhoto(photoId: _photoId!, radius: 20)
                  else
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          size: 40,
                          color: scheme.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.noteAddPhoto,
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  if (hasPhoto)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Material(
                        color: scheme.surface.withValues(alpha: 0.85),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: l10n.noteRemovePhoto,
                          onPressed: _busy ? null : _removeSelectedPhoto,
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                  if (hasPhoto)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: FilledButton.tonalIcon(
                        onPressed: _busy ? null : _pickPhoto,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(l10n.noteChangePhoto),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
            style: theme.textTheme.titleLarge,
            decoration: InputDecoration(
              labelText: l10n.noteTitleLabel,
              hintText: l10n.noteTitleHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            enabled: !_busy,
            minLines: 8,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: l10n.noteBodyLabel,
              hintText: l10n.noteBodyHint,
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

String _mimeFor(String name) {
  final ext = name.toLowerCase().split('.').last;
  return switch (ext) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };
}
