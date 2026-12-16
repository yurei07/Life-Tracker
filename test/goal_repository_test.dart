import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/goals/data/goal_repository.dart';
import 'package:life_tracker/features/sync/sync_change.dart';
import 'package:life_tracker/shared/document/document_block.dart';

void main() {
  late AppDatabase db;
  late GoalRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = GoalRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('цель создаётся и редактируется со всеми полями', () async {
    await repository.addGoal(
      title: 'Пробежать',
      description: 'Подготовиться к забегу',
      target: 40,
      unit: 'км',
      dueDay: '2026-12-31',
      icon: 'directions_run',
      color: 0xFF2E7D6B,
    );
    final created = (await repository.watchGoals().first).single;
    expect(created.target, 40);
    expect(created.unit, 'км');
    expect(created.dueDay, '2026-12-31');
    expect(created.icon, 'directions_run');
    expect(created.color, 0xFF2E7D6B);

    await repository.updateGoal(
      created.id,
      title: 'Пробежать марафон',
      description: 'Новая мотивация',
      target: 42.2,
      unit: 'км',
      dueDay: null,
      icon: 'flag',
      color: 0xFF7C9BFF,
    );

    final updated = (await repository.watchGoals().first).single;
    expect(updated.title, 'Пробежать марафон');
    expect(updated.description, 'Новая мотивация');
    expect(updated.target, 42.2);
    expect(updated.dueDay, isNull);
    expect(updated.icon, 'flag');
    expect(updated.createdAt, created.createdAt);
  });

  test('прогресс ограничивается диапазоном от нуля до цели', () async {
    await repository.addGoal(title: 'Цель', target: 12, unit: 'раз');
    final id = (await repository.watchGoals().first).single.id;

    await repository.updateProgress(id, 20);
    expect((await repository.watchGoals().first).single.progress, 12);

    await repository.updateProgress(id, -1);
    expect((await repository.watchGoals().first).single.progress, 0);

    await repository.updateProgress(id, 4.5);
    expect((await repository.watchGoals().first).single.progress, 4.5);
  });

  test('уменьшение цели при редактировании ограничивает прогресс', () async {
    await repository.addGoal(title: 'Цель', target: 100);
    final goal = (await repository.watchGoals().first).single;
    await repository.updateProgress(goal.id, 80);

    await repository.updateGoal(
      goal.id,
      title: goal.title,
      description: goal.description,
      target: 50,
      unit: goal.unit,
      dueDay: goal.dueDay,
      icon: goal.icon,
      color: goal.color,
    );

    expect((await repository.watchGoals().first).single.progress, 50);
  });

  test('createdAt выгружается и применяется из синхронизации', () async {
    await repository.addGoal(title: 'Локальная');
    final local = (await repository.watchGoals().first).single;
    final change = (await repository.changesSince(0)).single;
    expect(change.data['createdAt'], local.createdAt.millisecondsSinceEpoch);

    const changedAt = 2000000000000;
    const createdAt = 1500000000000;
    await repository.applyChanges([
      SyncChange(
        table: 'goals',
        id: 'remote',
        changedAt: changedAt,
        deleted: false,
        data: {'id': 'remote', 'title': 'С сервера', 'createdAt': createdAt},
      ),
    ]);

    final remote = await (db.select(
      db.goals,
    )..where((goal) => goal.id.equals('remote'))).getSingle();
    expect(remote.createdAt.millisecondsSinceEpoch, createdAt);
  });

  test('план цели сохраняется и синхронизируется', () async {
    final blocks = [
      DocumentBlock.create(DocumentBlockType.heading2)
          .copyWith(text: 'Метрика'),
      DocumentBlock.create(DocumentBlockType.todo).copyWith(text: 'Шаг'),
    ];
    await repository.addGoal(title: 'С блокнотом', blocks: blocks);
    final local = (await repository.watchGoals().first).single;
    expect(decodeDocumentBlocks(local.blocksJson), hasLength(2));

    final payload = (await repository.changesSince(0)).single.data;
    expect(payload['blocksJson'], contains('Метрика'));

    final restoredDb = AppDatabase(NativeDatabase.memory());
    addTearDown(restoredDb.close);
    final restored = GoalRepository(restoredDb);
    await restored.applyChanges(await repository.changesSince(0));
    final goal = (await restored.watchGoals().first).single;
    expect(decodeDocumentBlocks(goal.blocksJson).first.text, 'Метрика');
  });

  test('старый payload получает defaults и createdAt из changedAt', () async {
    const changedAt = 1500000000000;
    await repository.applyChanges([
      SyncChange(
        table: 'goals',
        id: 'legacy',
        changedAt: changedAt,
        deleted: false,
        data: {'id': 'legacy', 'title': 'Старая цель'},
      ),
    ]);

    final goal = await (db.select(
      db.goals,
    )..where((goal) => goal.id.equals('legacy'))).getSingle();
    expect(goal.description, '');
    expect(goal.icon, 'flag');
    expect(goal.color, 0xFF7C9BFF);
    expect(goal.progress, 0);
    expect(goal.target, 100);
    expect(goal.unit, '%');
    expect(goal.dueDay, isNull);
    expect(goal.createdAt.millisecondsSinceEpoch, changedAt);
  });

  test('галочка выполнения: отметка доводит до максимума, снятие — шаг назад', () async {
    await repository.addGoal(title: 'Прочитать книги', target: 10, unit: 'шт');
    final id = (await repository.watchGoals().first).single.id;

    await repository.setCompleted(id, true);
    expect((await repository.watchGoals().first).single.progress, 10);

    await repository.setCompleted(id, false);
    expect((await repository.watchGoals().first).single.progress, 9);

    // Повторное снятие не трогает цель, которая и так в работе.
    await repository.setCompleted(id, false);
    expect((await repository.watchGoals().first).single.progress, 9);
  });

  test('галочка у процентной цели: снятие возвращает на 5%', () async {
    await repository.addGoal(title: 'Сайт', target: 100, unit: '%');
    final id = (await repository.watchGoals().first).single.id;
    await repository.setCompleted(id, true);
    expect((await repository.watchGoals().first).single.progress, 100);
    await repository.setCompleted(id, false);
    expect((await repository.watchGoals().first).single.progress, 95);
  });

  test('этапы отмечаются из карточки, датируются и синхронизируются', () async {
    final blocks = [
      DocumentBlock.create(DocumentBlockType.heading2).copyWith(text: 'Шаги'),
      DocumentBlock.create(DocumentBlockType.todo).copyWith(text: 'Первый'),
      DocumentBlock.create(DocumentBlockType.todo).copyWith(text: 'Второй'),
    ];
    await repository.addGoal(title: 'С этапами', blocks: blocks);
    final goal = (await repository.watchGoals().first).single;
    final milestones = decodeDocumentBlocks(goal.blocksJson)
        .where((block) => block.type == DocumentBlockType.todo)
        .toList();
    final second = milestones[1];

    await repository.setMilestoneDone(goal.id, second.id, true);
    final updated = decodeDocumentBlocks(
      (await repository.watchGoals().first).single.blocksJson,
    );
    expect(updated.firstWhere((b) => b.id == second.id).checked, isTrue);
    expect(updated.firstWhere((b) => b.id == milestones[0].id).checked, isFalse);

    await repository.setMilestoneDate(goal.id, second.id, '2026-12-20');
    final dated = decodeDocumentBlocks(
      (await repository.watchGoals().first).single.blocksJson,
    );
    expect(dated.firstWhere((b) => b.id == second.id).dueDay, '2026-12-20');

    await repository.setMilestoneDate(goal.id, second.id, null);
    final cleared = decodeDocumentBlocks(
      (await repository.watchGoals().first).single.blocksJson,
    );
    expect(cleared.firstWhere((b) => b.id == second.id).dueDay, isNull);

    final restoredDb = AppDatabase(NativeDatabase.memory());
    addTearDown(restoredDb.close);
    final restored = GoalRepository(restoredDb);
    await restored.applyChanges(await repository.changesSince(0));
    final remote = decodeDocumentBlocks(
      (await restored.watchGoals().first).single.blocksJson,
    );
    expect(remote.firstWhere((b) => b.id == second.id).checked, isTrue);
    expect(remote.firstWhere((b) => b.id == second.id).dueDay, isNull);
  });

  test('цель без блокнота спокойно переживает отметки этапов', () async {
    await repository.addGoal(title: 'Без плана');
    final goal = (await repository.watchGoals().first).single;
    await repository.setMilestoneDone(goal.id, 'missing', true);
    await repository.setMilestoneDate(goal.id, 'missing', '2026-12-20');
    final unchanged = (await repository.watchGoals().first).single;
    expect(unchanged.blocksJson, isNull);
  });
}
