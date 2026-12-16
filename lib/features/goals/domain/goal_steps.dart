import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/shared/document/document_block.dart';

/// Шаг изменения прогресса цели: у процентов — 5, у остальных единиц — 1.
double goalStep(Goal goal) => goal.unit.trim() == '%' ? 5.0 : 1.0;

/// Процент выполнения цели, 0–100.
int goalPercent(Goal goal) {
  if (goal.target <= 0) return 0;
  return ((goal.progress / goal.target) * 100).round().clamp(0, 100);
}

/// Завершённая цель (100% и более) — уходит в архив.
bool goalCompleted(Goal goal) =>
    goal.target > 0 && goal.progress >= goal.target;

/// Этапы/вехи цели: пункты-«todo» из блокнота плана.
List<DocumentBlock> goalMilestones(Goal goal) => [
  for (final block in decodeDocumentBlocks(goal.blocksJson))
    if (block.type == DocumentBlockType.todo && block.text.trim().isNotEmpty)
      block,
];

/// Остальные блоки плана (заголовки, текст, списки) — без этапов.
List<DocumentBlock> goalPlanNotes(Goal goal) => [
  for (final block in decodeDocumentBlocks(goal.blocksJson))
    if (block.type != DocumentBlockType.todo && block.text.trim().isNotEmpty)
      block,
];

enum MilestoneStatus { done, overdue, dueToday, pending }

/// Статус этапа на день [today] (логический «сегодня»).
MilestoneStatus milestoneStatus(DocumentBlock block, DateTime today) {
  if (block.checked) return MilestoneStatus.done;
  final dueDay = block.dueDay;
  if (dueDay == null) return MilestoneStatus.pending;
  final due = dayOf(parseDayKey(dueDay));
  final current = dayOf(today);
  if (due.isBefore(current)) return MilestoneStatus.overdue;
  if (due == current) return MilestoneStatus.dueToday;
  return MilestoneStatus.pending;
}

/// Чистые преобразования блокнота — используются репозиторием.
List<DocumentBlock> withMilestoneDone(
  List<DocumentBlock> blocks,
  String blockId,
  bool done,
) => [
  for (final block in blocks)
    block.id == blockId ? block.copyWith(checked: done) : block,
];

List<DocumentBlock> withMilestoneDueDay(
  List<DocumentBlock> blocks,
  String blockId,
  String? dueDay,
) => [
  for (final block in blocks)
    block.id == blockId ? block.withDueDay(dueDay) : block,
];
