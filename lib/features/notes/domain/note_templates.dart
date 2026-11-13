import 'package:life_tracker/shared/document/document_block.dart';

enum NoteTemplate { blank, thoughts, finance, journal, german }

String noteTemplateTitle(NoteTemplate template, {required bool english}) =>
    switch (template) {
      NoteTemplate.blank => english ? 'Blank note' : 'Пустая заметка',
      NoteTemplate.thoughts => english ? 'Thoughts' : 'Мысли',
      NoteTemplate.finance => english ? 'Finances' : 'Финансы',
      NoteTemplate.journal => english ? 'Day journal' : 'Журнал дня',
      NoteTemplate.german => english ? 'German words' : 'Немецкий: слова',
    };

String noteTemplateHint(NoteTemplate template, {required bool english}) =>
    switch (template) {
      NoteTemplate.blank =>
        english ? 'Start from a clean page' : 'Начать с чистого листа',
      NoteTemplate.thoughts =>
        english ? "What's on my mind, plus ideas" : 'Что на уме и идеи',
      NoteTemplate.finance =>
        english ? 'Income, expenses, total' : 'Доходы, расходы, итог',
      NoteTemplate.journal =>
        english
            ? 'How the day went, wins, gratitude'
            : 'Как прошёл день, что получилось, благодарность',
      NoteTemplate.german =>
        english
            ? 'New words, examples, repetition'
            : 'Новые слова, примеры, повторение',
    };

/// Starting content for a new note: title, icon, folder and blocks.
class NoteSeed {
  const NoteSeed({
    required this.title,
    required this.icon,
    required this.folder,
    required this.blocks,
  });

  final String title;
  final String icon;
  final String folder;
  final List<DocumentBlock> blocks;
}

NoteSeed noteSeedFor(
  NoteTemplate template, {
  required DateTime day,
  required String dayText,
  required bool english,
}) {
  DocumentBlock block(DocumentBlockType type, [String text = '']) =>
      DocumentBlock.create(type).copyWith(text: text);

  switch (template) {
    case NoteTemplate.blank:
      return const NoteSeed(
        title: '',
        icon: 'sticky_note_2',
        folder: 'ideas',
        blocks: [],
      );
    case NoteTemplate.thoughts:
      return NoteSeed(
        title: english ? 'Thoughts · $dayText' : 'Мысли · $dayText',
        icon: 'sticky_note_2',
        folder: 'ideas',
        blocks: [
          block(
            DocumentBlockType.heading2,
            english ? "What's on my mind" : 'Что на уме',
          ),
          block(DocumentBlockType.paragraph),
          block(DocumentBlockType.heading2, english ? 'Ideas' : 'Идеи'),
          block(DocumentBlockType.bullet),
        ],
      );
    case NoteTemplate.finance:
      return NoteSeed(
        title: english ? 'Finances · $dayText' : 'Финансы · $dayText',
        icon: 'work',
        folder: 'knowledge',
        blocks: [
          block(
            DocumentBlockType.heading1,
            english ? 'Finances $dayText' : 'Финансы $dayText',
          ),
          block(DocumentBlockType.heading2, english ? 'Income' : 'Доходы'),
          block(DocumentBlockType.bullet),
          block(DocumentBlockType.heading2, english ? 'Expenses' : 'Расходы'),
          block(DocumentBlockType.bullet, english ? 'Food —' : 'Продукты —'),
          block(
            DocumentBlockType.bullet,
            english ? 'Transport —' : 'Транспорт —',
          ),
          block(DocumentBlockType.bullet, english ? 'Other —' : 'Прочее —'),
          block(DocumentBlockType.heading2, english ? 'Total' : 'Итого'),
          block(
            DocumentBlockType.paragraph,
            english ? 'Balance: ' : 'Остаток: ',
          ),
        ],
      );
    case NoteTemplate.journal:
      return NoteSeed(
        title: english ? 'Journal · $dayText' : 'Журнал · $dayText',
        icon: 'favorite',
        folder: 'journal',
        blocks: [
          block(DocumentBlockType.heading1, dayText),
          block(
            DocumentBlockType.heading2,
            english ? 'How the day went' : 'Как прошёл день',
          ),
          block(DocumentBlockType.paragraph),
          block(
            DocumentBlockType.heading2,
            english ? 'What went well' : 'Что получилось',
          ),
          block(DocumentBlockType.bullet),
          block(
            DocumentBlockType.heading2,
            english ? 'What to improve' : 'Что улучшить',
          ),
          block(DocumentBlockType.bullet),
          block(
            DocumentBlockType.heading2,
            english ? 'Gratitude' : 'Благодарность',
          ),
          block(DocumentBlockType.paragraph),
        ],
      );
    case NoteTemplate.german:
      return NoteSeed(
        title: 'Vokabeln · $dayText',
        icon: 'school',
        folder: 'knowledge',
        blocks: [
          block(DocumentBlockType.heading1, 'Vokabeln $dayText'),
          block(DocumentBlockType.heading2, 'Neue Wörter'),
          block(DocumentBlockType.bullet, 'der/die/das Wort — Übersetzung'),
          block(DocumentBlockType.heading2, 'Beispielsätze'),
          block(DocumentBlockType.paragraph),
          block(DocumentBlockType.heading2, 'Wiederholen'),
          block(DocumentBlockType.todo),
        ],
      );
  }
}
