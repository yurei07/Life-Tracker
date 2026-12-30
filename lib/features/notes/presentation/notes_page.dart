import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/media/media_client.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/notes/domain/note_templates.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/shared/async_view.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:life_tracker/shared/undo_delete.dart';

const _noteFolders = ['ideas', 'journal', 'knowledge'];

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _search = TextEditingController();
  String? _selectedFolder;
  String _selectedTag = '';
  String _sortBy = 'updated';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notesAsync = ref.watch(notesStreamProvider);
    final notes = notesAsync.value;
    final query = _search.text.trim().toLowerCase();
    var visible = notes?.where((note) {
      if (_selectedFolder != null && note.folder != _selectedFolder) {
        return false;
      }
      if (_selectedTag.isNotEmpty &&
          !note.tags.split(',').contains(_selectedTag)) {
        return false;
      }
      if (query.isEmpty) return true;
      return note.title.toLowerCase().contains(query) ||
          note.body.toLowerCase().contains(query) ||
          note.tags.toLowerCase().contains(query);
    }).toList();
    if (visible != null) {
      visible = [...visible]..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return switch (_sortBy) {
          'created' => b.createdAt.compareTo(a.createdAt),
          'title' => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          _ => b.updatedAt.compareTo(a.updatedAt),
        };
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notesTitle),
        actions: [
          if (notes != null && notes.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: l10n.notesSortLabel,
              icon: const Icon(Icons.sort),
              onSelected: (value) => setState(() => _sortBy = value),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'updated',
                  child: Text(l10n.notesSortUpdated),
                ),
                PopupMenuItem(
                  value: 'created',
                  child: Text(l10n.notesSortCreated),
                ),
                PopupMenuItem(
                  value: 'title',
                  child: Text(l10n.notesSortTitle),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: (notes?.isEmpty ?? true)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _pickTemplate(context),
              icon: const Icon(Icons.note_add_outlined),
              label: Text(l10n.noteNewTitle),
            ),
      body: notes == null
          ? loadingOrError(notesAsync.error)
          : InheritedNotesTag(
              selected: _selectedTag,
              onSelect: (tag) => setState(() => _selectedTag = tag),
              child: Column(
              children: [
                if (notes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l10n.notesSearchHint,
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                if (notes.isNotEmpty)
                  _NoteFolderFilter(
                    selected: _selectedFolder,
                    onChanged: (folder) =>
                        setState(() => _selectedFolder = folder),
                  ),
                if (notes.isNotEmpty) _NoteTagFilter(notes: notes),
                Expanded(
                  child: notes.isEmpty
                      ? _EmptyNotes(onCreate: () => _openEditor(context))
                      : visible!.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                query.isNotEmpty
                                    ? l10n.notesNothingFound
                                    : l10n.notesFolderEmpty,
                              ),
                              if (query.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () => setState(
                                    () {
                                      _search.clear();
                                      _selectedFolder = null;
                                    },
                                  ),
                                  child: Text(l10n.tasksFilterAll),
                                ),
                              ],
                            ],
                          ),
                        )
                      : _selectedFolder == null
                      ? _GroupedNotesList(notes: visible)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _NoteCard(note: visible![index]),
                        ),
                ),
              ],
            )),
    );
  }

  Future<void> _pickTemplate(BuildContext context) async {
    final locale = Localizations.localeOf(context);
    final english = locale.languageCode == 'en';
    final now = DateTime.now();
    final choice = await showModalBottomSheet<NoteTemplate>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                english ? 'New note' : 'Новая заметка',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
            ),
            for (final template in NoteTemplate.values)
              ListTile(
                leading: Icon(_templateIcon(template)),
                title: Text(noteTemplateTitle(template, english: english)),
                subtitle: Text(noteTemplateHint(template, english: english)),
                onTap: () => Navigator.of(sheetContext).pop(template),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    final seed = noteSeedFor(
      choice,
      day: now,
      dayText: DateFormat.yMMMMd(locale.toLanguageTag()).format(now),
      english: english,
    );
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(
          initialFolder: _selectedFolder,
          seed: choice == NoteTemplate.blank ? null : seed,
        ),
      ),
    );
  }

  IconData _templateIcon(NoteTemplate template) => switch (template) {
    NoteTemplate.blank => Icons.note_add_outlined,
    NoteTemplate.thoughts => Icons.lightbulb_outline,
    NoteTemplate.finance => Icons.account_balance_wallet_outlined,
    NoteTemplate.journal => Icons.menu_book_outlined,
    NoteTemplate.german => Icons.translate,
  };

  void _openEditor(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(initialFolder: _selectedFolder),
      ),
    );
  }
}

class _NoteFolderFilter extends StatelessWidget {
  const _NoteFolderFilter({required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(l10n.filterAll),
              selected: selected == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
          for (final folder in _noteFolders)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(
                  noteFolderIcon(folder),
                  size: 17,
                  color: selected == folder
                      ? scheme.surface
                      : scheme.onSurfaceVariant,
                ),
                label: Text(noteFolderName(context, folder)),
                selected: selected == folder,
                onSelected: (_) => onChanged(folder),
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupedNotesList extends StatelessWidget {
  const _GroupedNotesList({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final folder in _noteFolders) {
      final items = notes
          .where((note) => noteCategory(note) == folder)
          .toList();
      if (items.isEmpty) continue;
      children.add(
        Padding(
          padding: EdgeInsets.fromLTRB(4, children.isEmpty ? 4 : 20, 4, 10),
          child: Row(
            children: [
              Icon(noteFolderIcon(folder), size: 18),
              const SizedBox(width: 8),
              Text(
                noteFolderName(context, folder).toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(letterSpacing: 1.8, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Text(
                '${items.length}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      );
      for (final note in items) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _NoteCard(note: note),
          ),
        );
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: children,
    );
  }
}

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sticky_note_2_outlined, size: 64, color: scheme.primary),
            const SizedBox(height: 16),
            Text(l10n.notesEmpty, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: Text(l10n.noteNewTitle),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends ConsumerWidget {
  const _NoteCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final title = note.title.trim().isEmpty
        ? l10n.noteWithoutTitle
        : note.title;

    return Dismissible(
      key: ValueKey(note.id),
      direction: DismissDirection.endToStart,
      background: _SwipeDeleteBackground(scheme: scheme),
      onDismissed: (_) => _deleteNoteWithUndo(context, ref, note),
      child: Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => NoteEditorPage(note: note))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.photoId != null) ...[
                NotePhoto(photoId: note.photoId!, width: 76, height: 76),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.pinned ? '📌 $title' : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (note.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        note.body.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (note.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final tag in noteTags(note))
                            Text(
                              '#$tag',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      DateFormat.yMMMd(locale).add_Hm().format(note.updatedAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: '',
                onSelected: (value) async {
                  if (value == 'edit') {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NoteEditorPage(note: note),
                      ),
                    );
                  } else if (value == 'pin') {
                    ref
                        .read(noteRepositoryProvider)
                        .setNotePinned(note.id, !note.pinned);
                  } else if (value == 'task') {
                    await _convertNoteToTask(context, ref, note);
                  } else if (value == 'delete') {
                    _deleteNoteWithUndo(context, ref, note);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'pin',
                    child: ListTile(
                      leading: Icon(
                        note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                      ),
                      title: Text(
                        note.pinned ? l10n.taskUnpin : l10n.taskPin,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'task',
                    child: ListTile(
                      leading: const Icon(Icons.add_task),
                      title: Text(l10n.noteToTask),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: const Icon(Icons.edit_outlined),
                      title: Text(l10n.edit),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(l10n.delete),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Быстрая конвертация заметки в задачу: заголовок — из названия заметки,
/// текст — из блоков; дата не назначается, чтобы не «теряться» в бэклоге.
Future<void> _convertNoteToTask(
  BuildContext context,
  WidgetRef ref,
  Note note,
) async {
  final blocks = decodeDocumentBlocks(note.blocksJson, fallbackText: note.body);
  final text = documentPlainText(blocks).trim();
  final title = note.title.trim().isEmpty
      ? text.split('\n').firstOrNull ?? ''
      : note.title.trim();
  if (title.isEmpty) return;
  await ref
      .read(taskRepositoryProvider)
      .addTask(title, notes: text.isEmpty ? '' : text);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(context.l10n.noteTaskCreated)),
  );
}

Future<void> _deleteNoteWithUndo(
  BuildContext context,
  WidgetRef ref,
  Note note,
) async {
  final photoId = note.photoId;
  await deleteWithUndo(
    context,
    message: context.l10n.noteDeleted,
    delete: () => ref.read(noteRepositoryProvider).deleteNote(note.id),
    undo: () => ref.read(noteRepositoryProvider).restoreNote(note.id),
    // Фото с сервера удаляем только когда окно отмены закрылось:
    // иначе «Отменить» вернёт заметку с битой ссылкой на файл.
    commit: photoId == null
        ? null
        : () async {
            try {
              await ref.read(mediaClientProvider).delete(photoId);
            } catch (_) {
              // Файл на сервере можно убрать позже, заметка уже удалена.
            }
          },
  );
}

String noteCategory(Note note) =>
    _noteFolders.contains(note.folder) ? note.folder : 'ideas';

int noteFolderRank(String folder) => switch (folder) {
  'journal' => 1,
  'knowledge' => 2,
  _ => 0,
};

String noteFolderName(BuildContext context, String folder) => switch (folder) {
  'journal' => context.l10n.noteFolderJournal,
  'knowledge' => context.l10n.noteFolderKnowledge,
  _ => context.l10n.noteFolderIdeas,
};

IconData noteFolderIcon(String folder) => switch (folder) {
  'journal' => Icons.menu_book_outlined,
  'knowledge' => Icons.school_outlined,
  _ => Icons.lightbulb_outline,
};

class _SwipeDeleteBackground extends StatelessWidget {
  const _SwipeDeleteBackground({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }
}

class _NoteTagFilter extends StatelessWidget {
  const _NoteTagFilter({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    final tags = <String>{};
    for (final note in notes) {
      for (final tag in note.tags.split(',')) {
        final value = tag.trim();
        if (value.isNotEmpty) tags.add(value);
      }
    }
    if (tags.isEmpty) return const SizedBox.shrink();
    final selected = InheritedNotesTag.of(context);
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          for (final tag in tags.toList()..sort())
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(tag),
                selected: selected == tag,
                onSelected: (on) => InheritedNotesTag.set(context, on ? tag : ''),
              ),
            ),
        ],
      ),
    );
  }
}

class InheritedNotesTag extends InheritedWidget {
  const InheritedNotesTag({
    super.key,
    required super.child,
    required this.selected,
    required this.onSelect,
  });

  final String selected;
  final ValueChanged<String> onSelect;

  static String of(BuildContext context) {
    final widget = context
        .dependOnInheritedWidgetOfExactType<InheritedNotesTag>();
    return widget?.selected ?? '';
  }

  static void set(BuildContext context, String value) {
    final widget = context
        .getInheritedWidgetOfExactType<InheritedNotesTag>();
    widget?.onSelect(value);
  }

  @override
  bool updateShouldNotify(InheritedNotesTag oldWidget) =>
      selected != oldWidget.selected;
}
