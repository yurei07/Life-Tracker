import 'dart:convert';

import 'package:uuid/uuid.dart';

enum DocumentBlockType { paragraph, heading1, heading2, bullet, todo }

class DocumentBlock {
  const DocumentBlock({
    required this.id,
    this.type = DocumentBlockType.paragraph,
    this.text = '',
    this.checked = false,
    this.dueDay,
  });

  factory DocumentBlock.create([DocumentBlockType? type]) {
    return DocumentBlock(
      id: const Uuid().v4(),
      type: type ?? DocumentBlockType.paragraph,
    );
  }

  factory DocumentBlock.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String?;
    final dueDay = json['dueDay'];
    return DocumentBlock(
      id: json['id'] as String? ?? const Uuid().v4(),
      type: DocumentBlockType.values.firstWhere(
        (type) => type.name == typeName,
        orElse: () => DocumentBlockType.paragraph,
      ),
      text: json['text'] as String? ?? '',
      checked: json['checked'] as bool? ?? false,
      dueDay: dueDay is String && dueDay.isNotEmpty ? dueDay : null,
    );
  }

  final String id;
  final DocumentBlockType type;
  final String text;
  final bool checked;

  /// День вида `YYYY-MM-DD` для пункта-этапа; у остальных блоков пуст.
  final String? dueDay;

  DocumentBlock copyWith({
    DocumentBlockType? type,
    String? text,
    bool? checked,
  }) {
    return DocumentBlock(
      id: id,
      type: type ?? this.type,
      text: text ?? this.text,
      checked: checked ?? this.checked,
      dueDay: dueDay,
    );
  }

  DocumentBlock withDueDay(String? value) {
    return DocumentBlock(
      id: id,
      type: type,
      text: text,
      checked: checked,
      dueDay: value == null || value.isEmpty ? null : value,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'text': text,
    'checked': checked,
    if (dueDay != null) 'dueDay': dueDay,
  };
}

List<DocumentBlock> decodeDocumentBlocks(
  String? json, {
  String fallbackText = '',
}) {
  if (json != null && json.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) {
        return [
          for (final item in decoded)
            if (item is Map)
              DocumentBlock.fromJson(Map<String, dynamic>.from(item)),
        ];
      }
    } catch (_) {
      // Старый или повреждённый текст остаётся доступным как обычный абзац.
    }
  }
  if (fallbackText.trim().isEmpty) return [DocumentBlock.create()];
  return [DocumentBlock(id: const Uuid().v4(), text: fallbackText)];
}

String encodeDocumentBlocks(List<DocumentBlock> blocks) {
  return jsonEncode([for (final block in blocks) block.toJson()]);
}

String documentPlainText(Iterable<DocumentBlock> blocks) {
  return blocks
      .map((block) => block.text.trim())
      .where((text) => text.isNotEmpty)
      .join('\n');
}

List<String> extractWikiLinks(String text) {
  final matches = RegExp(r'\[\[([^\[\]]+)\]\]').allMatches(text);
  return matches
      .map((match) => match.group(1)?.trim() ?? '')
      .where((title) => title.isNotEmpty)
      .toSet()
      .toList();
}
