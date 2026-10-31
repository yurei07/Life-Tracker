import 'package:life_tracker/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:life_tracker/shared/document/document_block.dart';

class BlockEditor extends StatefulWidget {
  const BlockEditor({
    super.key,
    required this.initialBlocks,
    required this.onChanged,
    this.enabled = true,
  });

  final List<DocumentBlock> initialBlocks;
  final ValueChanged<List<DocumentBlock>> onChanged;
  final bool enabled;

  @override
  State<BlockEditor> createState() => _BlockEditorState();
}

class _BlockEditorState extends State<BlockEditor> {
  late final List<_EditableBlock> _rows;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBlocks.isEmpty
        ? [DocumentBlock.create()]
        : widget.initialBlocks;
    _rows = [for (final block in initial) _EditableBlock(block)];
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.controller.dispose();
    }
    super.dispose();
  }

  void _notify() {
    widget.onChanged([
      for (final row in _rows) row.block.copyWith(text: row.controller.text),
    ]);
  }

  void _add(DocumentBlockType type) {
    setState(() => _rows.add(_EditableBlock(DocumentBlock.create(type))));
    _notify();
  }

  void _remove(int index) {
    setState(() {
      final removed = _rows.removeAt(index);
      removed.controller.dispose();
      if (_rows.isEmpty) _rows.add(_EditableBlock(DocumentBlock.create()));
    });
    _notify();
  }

  void _move(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= _rows.length) return;
    setState(() {
      final row = _rows.removeAt(index);
      _rows.insert(next, row);
    });
    _notify();
  }

  String _typeName(DocumentBlockType type) {
    return switch (type) {
      DocumentBlockType.paragraph => context.l10n.blockText,
      DocumentBlockType.heading1 => context.l10n.blockHeading1,
      DocumentBlockType.heading2 => context.l10n.blockHeading2,
      DocumentBlockType.bullet => context.l10n.blockBullet,
      DocumentBlockType.todo => context.l10n.blockTodo,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (var index = 0; index < _rows.length; index++)
            _BlockRow(
              key: ValueKey(_rows[index].block.id),
              row: _rows[index],
              index: index,
              count: _rows.length,
              enabled: widget.enabled,
              typeName: _typeName(_rows[index].block.type),
              onTypeSelected: (type) {
                setState(
                  () => _rows[index].block = _rows[index].block.copyWith(
                    type: type,
                  ),
                );
                _notify();
              },
              onChanged: (_) => _notify(),
              onChecked: widget.enabled
                  ? (checked) {
                      setState(() {
                        _rows[index].block = _rows[index].block.copyWith(
                          checked: checked,
                        );
                      });
                      _notify();
                    }
                  : null,
              onMoveUp: index > 0 ? () => _move(index, -1) : null,
              onMoveDown: index < _rows.length - 1
                  ? () => _move(index, 1)
                  : null,
              onDelete: () => _remove(index),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final type in DocumentBlockType.values)
                  ActionChip(
                    avatar: Icon(_iconFor(type), size: 17),
                    label: Text(_typeName(type)),
                    onPressed: widget.enabled ? () => _add(type) : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableBlock {
  _EditableBlock(this.block)
    : controller = TextEditingController(text: block.text);

  DocumentBlock block;
  final TextEditingController controller;
}

class _BlockRow extends StatelessWidget {
  const _BlockRow({
    super.key,
    required this.row,
    required this.index,
    required this.count,
    required this.enabled,
    required this.typeName,
    required this.onTypeSelected,
    required this.onChanged,
    required this.onChecked,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
  });

  final _EditableBlock row;
  final int index;
  final int count;
  final bool enabled;
  final String typeName;
  final ValueChanged<DocumentBlockType> onTypeSelected;
  final ValueChanged<String> onChanged;
  final ValueChanged<bool>? onChecked;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = row.block.type;
    final textStyle = switch (type) {
      DocumentBlockType.heading1 => theme.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      DocumentBlockType.heading2 => theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      _ => theme.textTheme.bodyLarge,
    };

    return Padding(
      padding: const EdgeInsets.only(left: 6, top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (type == DocumentBlockType.todo)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Checkbox(
                value: row.block.checked,
                onChanged: enabled
                    ? (value) => onChecked?.call(value ?? false)
                    : null,
              ),
            )
          else if (type == DocumentBlockType.bullet)
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 15, 8, 0),
              child: Text('•'),
            )
          else
            const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: row.controller,
              enabled: enabled,
              onChanged: onChanged,
              minLines: 1,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              style: textStyle?.copyWith(
                decoration: type == DocumentBlockType.todo && row.block.checked
                    ? TextDecoration.lineThrough
                    : null,
              ),
              decoration: InputDecoration(
                hintText: type == DocumentBlockType.paragraph
                    ? context.l10n.blockHint
                    : typeName,
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: context.l10n.blockSettings,
            enabled: enabled,
            onSelected: (value) {
              if (value == 'up') onMoveUp?.call();
              if (value == 'down') onMoveDown?.call();
              if (value == 'delete') onDelete();
              if (value.startsWith('type:')) {
                onTypeSelected(
                  DocumentBlockType.values.byName(value.substring(5)),
                );
              }
            },
            itemBuilder: (context) => [
              for (final type in DocumentBlockType.values)
                PopupMenuItem(
                  value: 'type:${type.name}',
                  child: ListTile(
                    leading: Icon(_iconFor(type)),
                    title: Text(_nameFor(context, type)),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'up',
                enabled: onMoveUp != null,
                child: Text(context.l10n.blockMoveUp),
              ),
              PopupMenuItem(
                value: 'down',
                enabled: onMoveDown != null,
                child: Text(context.l10n.blockMoveDown),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(context.l10n.blockDelete),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DocumentView extends StatelessWidget {
  const DocumentView({super.key, required this.blocks});

  final List<DocumentBlock> blocks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks)
          if (block.text.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (block.type == DocumentBlockType.todo)
                    Padding(
                      padding: const EdgeInsets.only(top: 2, right: 8),
                      child: Icon(
                        block.checked
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 20,
                      ),
                    )
                  else if (block.type == DocumentBlockType.bullet)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text('•'),
                    ),
                  Expanded(
                    child: Text(
                      block.text,
                      style: switch (block.type) {
                        DocumentBlockType.heading1 =>
                          theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        DocumentBlockType.heading2 =>
                          theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        _ => theme.textTheme.bodyLarge?.copyWith(
                          decoration:
                              block.type == DocumentBlockType.todo &&
                                  block.checked
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      },
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

IconData _iconFor(DocumentBlockType type) {
  return switch (type) {
    DocumentBlockType.paragraph => Icons.notes,
    DocumentBlockType.heading1 => Icons.title,
    DocumentBlockType.heading2 => Icons.text_fields,
    DocumentBlockType.bullet => Icons.format_list_bulleted,
    DocumentBlockType.todo => Icons.checklist,
  };
}

String _nameFor(BuildContext context, DocumentBlockType type) {
  return switch (type) {
    DocumentBlockType.paragraph => context.l10n.blockText,
    DocumentBlockType.heading1 => context.l10n.blockHeading1,
    DocumentBlockType.heading2 => context.l10n.blockHeading2,
    DocumentBlockType.bullet => context.l10n.blockBullet,
    DocumentBlockType.todo => context.l10n.blockTodo,
  };
}
