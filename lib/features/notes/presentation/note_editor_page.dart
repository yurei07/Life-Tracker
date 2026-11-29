import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/shared/discard.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/media/media_client.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/domain/note_templates.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/settings/sync_settings_section.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/shared/document/block_editor.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:uuid/uuid.dart';

const _imageTypes = XTypeGroup(
  label: 'images',
  extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif'],
  mimeTypes: ['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
);

class NoteEditorPage extends ConsumerStatefulWidget {
  const NoteEditorPage({super.key, this.note, this.initialFolder, this.seed});

  final Note? note;
  final String? initialFolder;
  final NoteSeed? seed;

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _tags;
  late List<DocumentBlock> _blocks;
  late String _icon;
  late String _folder;
  Uint8List? _photoBytes;
  String _photoMime = 'image/jpeg';
  late String? _photoId;
  bool _removePhoto = false;
  bool _busy = false;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    final seed = widget.seed;
    _title = TextEditingController(text: note?.title ?? seed?.title ?? '');
    _tags = TextEditingController(text: note?.tags.replaceAll(',', ', ') ?? '');
    _blocks = note == null && seed != null && seed.blocks.isNotEmpty
        ? seed.blocks
        : decodeDocumentBlocks(
            note?.blocksJson,
            fallbackText: note?.body ?? '',
          );
    _icon = note?.icon ?? seed?.icon ?? 'sticky_note_2';
    _folder = note?.folder ?? seed?.folder ?? widget.initialFolder ?? 'ideas';
    _photoId = note?.photoId;
  }

  @override
  void setState(VoidCallback fn) {
    _touched = true;
    super.setState(fn);
  }

  @override
  void dispose() {
    _title.dispose();
    _tags.dispose();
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
    final body = documentPlainText(_blocks);
    if (title.isEmpty &&
        body.isEmpty &&
        _photoId == null &&
        _photoBytes == null) {
      _showMessage(l10n.noteEmptyError);
      return;
    }

    setState(() => _busy = true);
    try {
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
            l10n.notePhotoUploadFailed(syncErrorText(l10n, error.code)),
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
      await repo.addNote(
        title: title,
        body: body,
        photoId: photoId,
        blocks: _blocks,
        tags: _tags.text.split(','),
        icon: _icon,
        folder: _folder,
      );
    } else {
      await repo.updateNote(
        note.id,
        title: title,
        body: body,
        photoId: photoId,
        blocks: _blocks,
        tags: _tags.text.split(','),
        icon: _icon,
        folder: _folder,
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
    } catch (error, stack) {
      debugPrint('save failed: $error\n$stack');
      if (mounted) {
        setState(() => _busy = false);
        _showMessage(context.l10n.syncErrorUnknown);
      }
    }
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasPhoto = _photoBytes != null || (_photoId != null && !_removePhoto);
    final isNew = widget.note == null;

    return PopScope(
      canPop: !_touched || _busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await confirmDiscard(context);
        if (discard && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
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
          Text(l10n.noteFolderLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'ideas', label: Text(l10n.noteFolderIdeas)),
              ButtonSegment(
                value: 'journal',
                label: Text(l10n.noteFolderJournal),
              ),
              ButtonSegment(
                value: 'knowledge',
                label: Text(l10n.noteFolderKnowledge),
              ),
            ],
            selected: {_folder},
            onSelectionChanged: _busy
                ? null
                : (selection) => setState(() => _folder = selection.first),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _icon,
                  decoration: InputDecoration(
                    labelText: context.l10n.iconLabel,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'sticky_note_2',
                      child: Text(context.l10n.noteCategoryNote),
                    ),
                    DropdownMenuItem(
                      value: 'school',
                      child: Text(context.l10n.iconSchool),
                    ),
                    DropdownMenuItem(
                      value: 'fitness_center',
                      child: Text(context.l10n.iconWorkout),
                    ),
                    DropdownMenuItem(
                      value: 'work',
                      child: Text(context.l10n.iconWork),
                    ),
                    DropdownMenuItem(
                      value: 'favorite',
                      child: Text(context.l10n.iconPersonal),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _icon = value ?? _icon),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _tags,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: context.l10n.noteTagsLabel,
                    hintText: context.l10n.noteTagsHint,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BlockEditor(
            initialBlocks: _blocks,
            enabled: !_busy,
            onChanged: (blocks) => setState(() => _blocks = blocks),
          ),
          const SizedBox(height: 12),
          _WikiLinks(
            text: documentPlainText(_blocks),
            title: _title.text.trim(),
            noteId: widget.note?.id,
          ),
        ],
      ),
    ),
    );
  }
}

class _WikiLinks extends ConsumerWidget {
  const _WikiLinks({
    required this.text,
    required this.title,
    required this.noteId,
  });

  final String text;
  final String title;
  final String? noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesStreamProvider).value ?? const <Note>[];
    final links = extractWikiLinks(text);
    final backlinks = title.isEmpty
        ? const <Note>[]
        : notes.where((note) {
            if (note.id == noteId) return false;
            return extractWikiLinks(note.body)
                .any((link) => link.toLowerCase() == title.toLowerCase());
          }).toList();
    if (links.isEmpty && backlinks.isEmpty) return const SizedBox.shrink();

    void open(String linkedTitle) {
      for (final note in notes) {
        if (note.title.toLowerCase() == linkedTitle.toLowerCase()) {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)));
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.noteLinkNotCreated(linkedTitle))),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (links.isNotEmpty) ...[
          Text(
            context.l10n.noteLinks,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final link in links)
                ActionChip(
                  avatar: const Icon(Icons.link, size: 17),
                  label: Text(link),
                  onPressed: () => open(link),
                ),
            ],
          ),
        ],
        if (backlinks.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            context.l10n.noteBacklinks,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final note in backlinks)
                ActionChip(
                  avatar: const Icon(Icons.arrow_back, size: 17),
                  label: Text(note.title),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => NoteEditorPage(note: note),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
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
