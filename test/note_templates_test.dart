import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/features/notes/domain/note_templates.dart';
import 'package:life_tracker/shared/document/document_block.dart';

void main() {
  final day = DateTime(2026, 11, 13);

  test('пустой шаблон не добавляет содержимого', () {
    final seed = noteSeedFor(
      NoteTemplate.blank,
      day: day,
      dayText: '13 ноября 2026',
      english: false,
    );
    expect(seed.blocks, isEmpty);
    expect(seed.title, '');
  });

  test('шаблон финансов по-русски начинается с заголовка и идёт в знания', () {
    final seed = noteSeedFor(
      NoteTemplate.finance,
      day: day,
      dayText: '13 ноября 2026',
      english: false,
    );
    expect(seed.title, 'Финансы · 13 ноября 2026');
    expect(seed.folder, 'knowledge');
    expect(seed.blocks.first.type, DocumentBlockType.heading1);
    expect(
      seed.blocks.where((block) => block.type == DocumentBlockType.heading2),
      hasLength(3),
    );
  });

  test('журнал дня кладётся в папку журнала и содержит благодарность', () {
    final seed = noteSeedFor(
      NoteTemplate.journal,
      day: day,
      dayText: 'Nov 13, 2026',
      english: true,
    );
    expect(seed.folder, 'journal');
    expect(seed.blocks.any((block) => block.text == 'Gratitude'), isTrue);
  });

  test('немецкие слова содержат чекбокс для повторения', () {
    final seed = noteSeedFor(
      NoteTemplate.german,
      day: day,
      dayText: '13.11.2026',
      english: false,
    );
    expect(seed.blocks.last.type, DocumentBlockType.todo);
    expect(seed.blocks.first.text, 'Vokabeln 13.11.2026');
  });
}
