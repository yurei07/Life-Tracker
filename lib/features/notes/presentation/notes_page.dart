import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/media/media_client.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/notes/presentation/note_photo.dart';
import 'package:life_tracker/shared/async_view.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _search = TextEditingController();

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
    final visible = notes == null || query.isEmpty
        ? notes?.toList()
        : notes.where((note) {
            return note.title.toLowerCase().contains(query) ||
                note.body.toLowerCase().contains(query) ||
                note.tags.toLowerCase().contains(query);
          }).toList();
    visible?.sort(
      (a, b) => noteFolderRank(a.folder).compareTo(noteFolderRank(b.folder)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.note_add_outlined),
        label: Text(l10n.noteNewTitle),
      ),
      body: notes == null
          ? loadingOrError(notesAsync.error)
          : Column(
              children: [
                if (notes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: context.l10n.notesSearchHint,
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                Expanded(
                  child: notes.isEmpty
                      ? _EmptyNotes(onCreate: () => _openEditor(context))
                      : visible!.isEmpty
                      ? Center(child: Text(context.l10n.notesNothingFound))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _NoteCard(note: visible[index]),
                        ),
                ),
              ],
            ),
    );
  }

  void _openEditor(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const NoteEditorPage()));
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
    final baseTitle = note.title.trim().isEmpty
        ? l10n.noteWithoutTitle
        : note.title;
    final title = '${noteFolderName(context, note.folder)} · $baseTitle';

    return Card(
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
                      title,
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
                  } else if (value == 'delete') {
                    await _confirmDelete(context, ref, note);
                  }
                },
                itemBuilder: (context) => [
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
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.noteDeleteTitle),
        content: Text(l10n.noteDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(noteRepositoryProvider).deleteNote(note.id);
    final photoId = note.photoId;
    if (photoId == null) return;
    try {
      await ref.read(mediaClientProvider).delete(photoId);
    } catch (_) {
      // Файл на сервере можно убрать позже, заметка уже удалена.
    }
  }
}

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
