import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/shared/document/document_block.dart';

void main() {
  test('блоки переживают JSON round-trip', () {
    final blocks = [
      DocumentBlock.create(DocumentBlockType.heading1).copyWith(text: 'План'),
      DocumentBlock.create(DocumentBlockType.todo)
          .copyWith(text: 'Сделать', checked: true),
      DocumentBlock.create(DocumentBlockType.bullet).copyWith(text: 'Пункт'),
    ];

    final restored = decodeDocumentBlocks(encodeDocumentBlocks(blocks));

    expect(restored, hasLength(3));
    expect(restored[0].type, DocumentBlockType.heading1);
    expect(restored[0].text, 'План');
    expect(restored[1].checked, isTrue);
    expect(restored[2].type, DocumentBlockType.bullet);
    expect(documentPlainText(restored), 'План\nСделать\nПункт');
  });

  test('старый текст становится абзацем', () {
    final blocks = decodeDocumentBlocks(null, fallbackText: 'Старый текст');
    expect(blocks, hasLength(1));
    expect(blocks.single.type, DocumentBlockType.paragraph);
    expect(blocks.single.text, 'Старый текст');
  });

  test('пустой или повреждённый JSON не ломает редактор', () {
    expect(decodeDocumentBlocks('не json'), hasLength(1));
    expect(decodeDocumentBlocks('{"bad": true}'), hasLength(1));
    expect(decodeDocumentBlocks(''), hasLength(1));
  });

  test('wiki-ссылки извлекаются без дублей', () {
    expect(
      extractWikiLinks('Связать [[Учёба]] и [[Тренировки]], снова [[Учёба]]'),
      ['Учёба', 'Тренировки'],
    );
    expect(extractWikiLinks('Без ссылок'), isEmpty);
  });

  test('дата этапа переживает JSON round-trip и читается из старого JSON', () {
    final blocks = [
      DocumentBlock.create(DocumentBlockType.todo)
          .copyWith(text: 'Шаг')
          .withDueDay('2026-12-20'),
      DocumentBlock.create(DocumentBlockType.todo).copyWith(text: 'Без даты'),
    ];
    final restored = decodeDocumentBlocks(encodeDocumentBlocks(blocks));
    expect(restored[0].dueDay, '2026-12-20');
    expect(restored[0].checked, isFalse);
    expect(restored[1].dueDay, isNull);

    final legacy = decodeDocumentBlocks(
      '[{"id":"a","type":"todo","text":"Старый","checked":true}]',
    );
    expect(legacy.single.dueDay, isNull);
    expect(legacy.single.checked, isTrue);

    final edited = blocks[0].copyWith(text: 'Шаг (обновлён)');
    expect(edited.dueDay, '2026-12-20');
    expect(edited.withDueDay(null).dueDay, isNull);
  });
}
