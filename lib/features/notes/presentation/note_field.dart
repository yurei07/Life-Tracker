import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/shared/document/document_block.dart';

/// Быстрое поле заметки: одна сплошная область текста, собранная из
/// блоков. Энтер создаёт новую строку, Backspace на пустой строке
/// склеивает с предыдущей, у чекбокс-строк живая галочка.
/// Панель инструментов сверху вызывает методы [toggleTodo],
/// [makeHeading], [makeBullet] через GlobalKey<NoteFieldState>.
class NoteField extends StatefulWidget {
  const NoteField({
    super.key,
    required this.initialBlocks,
    required this.onChanged,
    this.enabled = true,
  });

  final List<DocumentBlock> initialBlocks;
  final ValueChanged<List<DocumentBlock>> onChanged;
  final bool enabled;

  @override
  State<NoteField> createState() => NoteFieldState();
}

class NoteFieldState extends State<NoteField> {
  late final List<_Row> _rows;
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBlocks.isEmpty
        ? [DocumentBlock.create()]
        : widget.initialBlocks;
    _rows = [
      for (final block in initial)
        _Row(block, onFocus: () {
          _focusedIndex = _rows.indexWhere((row) => row.block.id == block.id);
        }),
    ];
    _focusedIndex = _rows.length - 1;
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.controller.dispose();
      row.focus.dispose();
    }
    super.dispose();
  }

  void _notify() {
    widget.onChanged([
      for (final row in _rows)
        row.block.copyWith(text: row.controller.text),
    ]);
  }

  void _setType(DocumentBlockType type) {
    if (!_rows.any((row) => row.focus.hasFocus)) {
      _focusedIndex = _rows.length - 1;
    }
    if (_focusedIndex < 0 || _focusedIndex >= _rows.length) return;
    final row = _rows[_focusedIndex];
    final next = row.block.type == type
        ? DocumentBlockType.paragraph
        : type;
    setState(() {
      row.block = row.block.copyWith(type: next);
    });
    _notify();
  }

  /// Чекбокс-строка: переключает тип текущей строки, а без фокуса
  /// добавляет новую строку с галочкой в конец.
  void toggleTodo() {
    if (!_rows.any((row) => row.focus.hasFocus)) {
      _insertAfter(_rows.length - 1, DocumentBlockType.todo);
      return;
    }
    _setType(DocumentBlockType.todo);
  }

  void makeHeading() => _setType(DocumentBlockType.heading2);

  void makeBullet() => _setType(DocumentBlockType.bullet);

  void _insertAfter(int index, DocumentBlockType type) {
    final block = DocumentBlock.create(type);
    final row = _Row(block, onFocus: () {
      _focusedIndex = _rows.indexWhere((r) => r.block.id == block.id);
    });
    setState(() => _rows.insert(index + 1, row));
    _focusedIndex = index + 1;
    row.focus.requestFocus();
    _notify();
  }

  void _removeAt(int index) {
    if (_rows.length <= 1) return;
    setState(() => _rows.removeAt(index));
    _focusedIndex = index > 0 ? index - 1 : 0;
    if (_focusedIndex < _rows.length) {
      _rows[_focusedIndex].focus.requestFocus();
      _moveCursorToEnd(_rows[_focusedIndex].controller);
    }
    _notify();
  }

  void _moveCursorToEnd(TextEditingController controller) {
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event, int index) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final controller = _rows[index].controller;
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      final selection = controller.selection;
      final atEnd = selection.baseOffset >= controller.text.length;
      if (!atEnd) return KeyEventResult.ignored;
      _insertAfter(index, DocumentBlockType.paragraph);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        controller.text.isEmpty) {
      _removeAt(index);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _toggleChecked(int index, bool checked) {
    HapticFeedback.selectionClick();
    setState(() {
      _rows[index].block = _rows[index].block.copyWith(checked: checked);
    });
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < _rows.length; index++)
          _buildRow(theme, scheme, index),
      ],
    );
  }

  Widget _buildRow(ThemeData theme, ColorScheme scheme, int index) {
    final row = _rows[index];
    final type = row.block.type;
    final isTodo = type == DocumentBlockType.todo;
    final style = switch (type) {
      DocumentBlockType.heading1 => theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      DocumentBlockType.heading2 => theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      _ => theme.textTheme.bodyLarge,
    };

    return Focus(
      onKeyEvent: (node, event) => _onKey(node, event, index),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            height: 44,
            child: isTodo
                ? Checkbox(
                    value: row.block.checked,
                    onChanged: widget.enabled
                        ? (checked) => _toggleChecked(
                            index,
                            checked ?? false,
                          )
                        : null,
                  )
                : type == DocumentBlockType.bullet
                ? const Padding(
                    padding: EdgeInsets.only(top: 14),
                    child: Text('•'),
                  )
                : null,
          ),
          Expanded(
            child: TextField(
              controller: row.controller,
              focusNode: row.focus,
              enabled: widget.enabled,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              style: style?.copyWith(
                decoration: isTodo && row.block.checked
                    ? TextDecoration.lineThrough
                    : null,
                color: isTodo && row.block.checked
                    ? scheme.onSurfaceVariant
                    : null,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: type == DocumentBlockType.paragraph
                    ? context.l10n.noteFieldHint
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row {
  _Row(this.block, {required this.onFocus}) : controller = TextEditingController(text: block.text) {
    focus.addListener(onFocus);
  }

  DocumentBlock block;
  final TextEditingController controller;
  final FocusNode focus = FocusNode();
  final VoidCallback onFocus;
}
