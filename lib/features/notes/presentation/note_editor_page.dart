import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/shared/discard.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/media/media_client.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/notes/presentation/note_field.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/features/notes/domain/note_templates.dart';
import 'package:life_tracker/features/sync/sync_service.dart';
import 'package:life_tracker/features/settings/sync_settings_section.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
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
  late List<DocumentBlock> _blocks;
  late String _icon;
  late String _folder;
  late List<String> _tags;
  late String? _linkedGoalId;
  late String? _linkedTaskId;
  final _fieldKey = GlobalKey<NoteFieldState>();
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
    _blocks = note == null && seed != null && seed.blocks.isNotEmpty
        ? seed.blocks
        : decodeDocumentBlocks(
            note?.blocksJson,
            fallbackText: note?.body ?? '',
          );
    _icon = note?.icon ?? seed?.icon ?? 'sticky_note_2';
    _folder = note?.folder ?? seed?.folder ?? widget.initialFolder ?? 'ideas';
    _tags = note == null ? [] : noteTags(note);
    _linkedGoalId = note?.linkedGoalId;
    _linkedTaskId = note?.linkedTaskId;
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
        tags: _tags,
        icon: _icon,
        folder: _folder,
        linkedGoalId: _linkedGoalId,
        linkedTaskId: _linkedTaskId,
      );
    } else {
      await repo.updateNote(
        note.id,
        title: title,
        body: body,
        photoId: photoId,
        blocks: _blocks,
        tags: _tags,
        icon: _icon,
        folder: _folder,
        linkedGoalId: _linkedGoalId,
        linkedTaskId: _linkedTaskId,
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

  Future<void> _addTag() async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final tag = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.noteTagAdd),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(
            labelText: l10n.noteTagAddHint,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              controller.text.trim(),
            ),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (tag == null || tag.isEmpty) return;
    setState(() {
      _tags = normalizeNoteTags([..._tags, tag]).split(',');
    });
  }

  Future<void> _pickLink() async {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sectionStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    );
    final goals = ref.read(goalsStreamProvider).value ?? const <Goal>[];
    final tasks = ref.read(tasksStreamProvider).value ?? const <Task>[];
    final activeGoals = [
      for (final goal in goals) if (goal.deletedAt == null) goal,
    ];
    final openTasks = [
      for (final task in tasks)
        if (task.deletedAt == null && !task.done) task,
    ];

    final selected = await showDialog<({String? goalId, String? taskId})>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.noteLinkChoose),
        children: [
          if (activeGoals.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Text(l10n.noteLinkGoal, style: sectionStyle),
            ),
            for (final goal in activeGoals)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(
                  (goalId: goal.id, taskId: null),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flag_outlined, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(goal.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
          ],
          if (openTasks.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Text(l10n.noteLinkTask, style: sectionStyle),
            ),
            for (final task in openTasks)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(
                  (goalId: null, taskId: task.id),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.checklist_outlined, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
          ],
          if (_linkedGoalId != null || _linkedTaskId != null)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(
                (goalId: null, taskId: null),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link_off_outlined, size: 18),
                  const SizedBox(width: 10),
                  Text(l10n.noteLinkClear),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null) return;
    setState(() {
      _linkedGoalId = selected.goalId;
      _linkedTaskId = selected.taskId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasPhoto = _photoBytes != null || (_photoId != null && !_removePhoto);
    final isNew = widget.note == null;

    final goals = ref.watch(goalsStreamProvider).value ?? const <Goal>[];
    final tasks = ref.watch(tasksStreamProvider).value ?? const <Task>[];
    final linkedGoal = goals.where((goal) => goal.id == _linkedGoalId).firstOrNull;
    final linkedTask = tasks.where((task) => task.id == _linkedTaskId).firstOrNull;
    final linkedTitle = linkedGoal?.title ?? linkedTask?.title;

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
          DropdownButtonFormField<String>(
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
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'ideas',
                label: Text(l10n.noteFolderIdeas),
              ),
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
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in _tags)
                  InputChip(
                    avatar: const Icon(Icons.tag, size: 15),
                    label: Text(tag),
                    onDeleted: _busy
                        ? null
                        : () => setState(
                            () => _tags = [..._tags]..remove(tag),
                          ),
                  ),
              ],
            ),
          ],
          if (linkedTitle != null) ...[
            const SizedBox(height: 12),
            ActionChip(
              avatar: Icon(
                linkedGoal != null ? Icons.flag : Icons.checklist,
                size: 16,
              ),
              label: Text(
                '${linkedGoal != null ? l10n.noteLinkGoal : l10n.noteLinkTask}: '
                '$linkedTitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: _pickLink,
            ),
          ],
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.noteToolbarTodo,
                    onPressed: _busy
                        ? null
                        : () => _fieldKey.currentState?.toggleTodo(),
                    icon: const Icon(Icons.checklist),
                  ),
                  IconButton(
                    tooltip: l10n.noteToolbarHeading,
                    onPressed: _busy
                        ? null
                        : () => _fieldKey.currentState?.makeHeading(),
                    icon: const Icon(Icons.title),
                  ),
                  IconButton(
                    tooltip: l10n.noteToolbarList,
                    onPressed: _busy
                        ? null
                        : () => _fieldKey.currentState?.makeBullet(),
                    icon: const Icon(Icons.format_list_bulleted),
                  ),
                  IconButton(
                    tooltip: l10n.noteToolbarTag,
                    onPressed: _busy ? null : _addTag,
                    icon: const Icon(Icons.tag),
                  ),
                  IconButton(
                    tooltip: l10n.noteToolbarLink,
                    onPressed: _busy ? null : _pickLink,
                    icon: const Icon(Icons.link),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: NoteField(
                key: _fieldKey,
                initialBlocks: _blocks,
                enabled: !_busy,
                onChanged: (blocks) => _blocks = blocks,
              ),
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _busy ? null : _pickPhoto,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 180,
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
                          size: 36,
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
                ],
              ),
            ),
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
