import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:life_tracker/app.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/dates.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/data/database/database_provider.dart';
import 'package:life_tracker/features/habits/data/habit_repository.dart';
import 'package:life_tracker/features/goals/data/goal_repository.dart';
import 'package:life_tracker/features/graph/presentation/graph_page.dart';
import 'package:life_tracker/features/today/domain/home_layout.dart';
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_tracker/shared/document/document_block.dart';
import 'package:life_tracker/shared/dot_matrix_text.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  AppDatabase db,
  SharedPreferences prefs, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const LifeTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({
      'sync.intervalMinutes': 0,
      'sync.autoOnStart': false,
      'settings.locale': 'ru',
    });
    prefs = await SharedPreferences.getInstance();
    await initializeDateFormatting();

    final today = dayKey(DateTime.now());
    final habits = HabitRepository(db);
    await habits.createHabit(
      const HabitDraft(
        name: 'Читать',
        kind: HabitKind.check,
        target: 1,
        unit: '',
        schedule: ScheduleKind.daily,
        weekdays: 0x7F,
        timesPerWeek: 3,
        color: 0xFF2E7D6B,
      ),
    );
    final tasks = TaskRepository(db);
    await tasks.addTask('Позвонить в клинику', dueDay: today);
    await tasks.addTask('Купить хлеб', dueDay: today);
    final all = await tasks.watchTasks().first;
    await tasks.setDone(all.last.id, true);
    await NoteRepository(db).addNote(title: 'Идея', body: 'Записать мысль');
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('главная показывает прогресс, дела, привычки и заметки', (
    tester,
  ) async {
    await _pumpApp(tester, db, prefs);

    expect(find.text('Дела · 1/2'), findsOneWidget);
    expect(find.text('Дела на сегодня'), findsOneWidget);
    expect(find.text('Позвонить в клинику'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Привычки на сегодня'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Привычки на сегодня'), findsOneWidget);
    expect(find.text('Читать'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Заметки'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Заметки'), findsOneWidget);
    expect(find.textContaining('Идея'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('главная не ломается на широком экране', (tester) async {
    await _pumpApp(tester, db, prefs, size: const Size(1280, 800));

    // Bento-шапка: dot-matrix приветствие, бейдж XP и граф по умолчанию.
    expect(find.byType(DotMatrixText), findsOneWidget);
    expect(find.text('Граф связей'), findsOneWidget);
    expect(find.textContaining('Сезон 1'), findsOneWidget);
    expect(find.text('Дела · 1/2'), findsOneWidget);
    expect(find.text('Дела на сегодня'), findsOneWidget);
    // Поиск в шапке компактный и не растягивается на всю свободную ширину.
    expect(
      tester.getSize(find.byType(TextField).first).width,
      lessThanOrEqualTo(300),
    );
    // Заголовки секций находятся внутри своих карточек.
    for (final title in [
      'Дела на сегодня',
      'Привычки на сегодня',
      'Мои цели',
      'Заметки',
      'Активность за 12 недель',
    ]) {
      expect(
        find.ancestor(of: find.text(title), matching: find.byType(Card)),
        findsOneWidget,
        reason: 'заголовок «$title» должен быть внутри карточки',
      );
    }
    // Справа граф сверху, под ним цели.
    expect(
      tester.getTopLeft(find.text('Граф связей')).dy,
      lessThan(tester.getTopLeft(find.text('Мои цели')).dy),
    );
    // Нижний ряд: активность и заметки одинаковой высоты.
    final activityCard = find
        .ancestor(
          of: find.text('Активность за 12 недель'),
          matching: find.byType(Card),
        )
        .first;
    final notesCard = find
        .ancestor(of: find.text('Заметки'), matching: find.byType(Card))
        .first;
    expect(
      tester.getSize(activityCard).height,
      tester.getSize(notesCard).height,
    );
    await tester.scrollUntilVisible(
      find.text('Читать'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Читать'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Заметки'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Заметки'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('вкладка заметок открывается и показывает заметку', (
    tester,
  ) async {
    await _pumpApp(tester, db, prefs);

    await tester.tap(find.byIcon(Icons.sticky_note_2_outlined).last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Идея'), findsOneWidget);
    expect(find.text('Новая заметка'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('карта активности открывается по иконке «i» и закрывается', (
    tester,
  ) async {
    await _pumpApp(tester, db, prefs);

    final title = find.text('Активность за 12 недель');
    await tester.scrollUntilVisible(
      title,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    // 12 недель × 7 дней: у каждой прошедшей клетки есть подсказка.
    expect(
      find.descendant(
        of: find.ancestor(of: title, matching: find.byType(Card)),
        matching: find.byType(Tooltip),
      ),
      findsWidgets,
    );
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: title, matching: find.byType(Card)),
        matching: find.byIcon(Icons.info_outline),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Что показывает эта карта'), findsOneWidget);
    expect(find.textContaining('N раз в неделю'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    expect(find.text('Что показывает эта карта'), findsNothing);
    await _closeApp(tester);
  });

  testWidgets('подзадачи видны на главной и отмечаются сразу', (tester) async {
    final tasks = TaskRepository(db);
    final today = dayKey(DateTime.now());
    await tasks.addTask(
      'Собрать портфель',
      dueDay: today,
      subtasks: const [
        TaskSubtaskDraft(title: 'Положить учебники'),
        TaskSubtaskDraft(title: 'Зарядить телефон'),
      ],
    );
    await _pumpApp(tester, db, prefs);

    final summary = find.text('Выполнено 0 из 2 · 0%');
    await tester.scrollUntilVisible(
      summary,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Собрать портфель'), findsOneWidget);
    expect(summary, findsOneWidget);

    await tester.tap(summary);
    await tester.pumpAndSettle();
    expect(find.text('Положить учебники'), findsOneWidget);

    await tester.tap(find.text('Положить учебники'));
    await tester.pumpAndSettle();
    expect(find.text('Выполнено 1 из 2 · 50%'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('режим кастомизации скрывает блок и возвращает его', (
    tester,
  ) async {
    await _pumpApp(tester, db, prefs);

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();

    expect(find.text('Настроить главный экран'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.text('Дела · 1/2'), findsNothing);
    expect(find.text('Дела на сегодня'), findsOneWidget);
    final raw = prefs.getString('home.layout.v1');
    expect(raw, isNotNull);
    expect(raw, contains('dayProgress'));

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    // Возвращаем именно «Прогресс дня»: в скрытых ещё лежит graph.
    final dayProgressRow = find.ancestor(
      of: find.text('Прогресс дня'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(
        of: dayProgressRow,
        matching: find.byIcon(Icons.visibility_outlined),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.text('Дела · 1/2'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('цель и её этап отмечаются галочкой прямо на главной', (
    tester,
  ) async {
    await GoalRepository(db).addGoal(
      title: 'Прочитать 12 книг',
      target: 12,
      unit: 'шт',
      blocks: [
        DocumentBlock.create(DocumentBlockType.heading2).copyWith(text: 'Шаги'),
        DocumentBlock.create(DocumentBlockType.todo)
            .copyWith(text: 'Первая книга'),
      ],
    );
    await _pumpApp(tester, db, prefs);

    final goalTitle = find.text('Прочитать 12 книг');
    await tester.scrollUntilVisible(
      goalTitle,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    final card = find
        .ancestor(of: goalTitle, matching: find.byType(Card))
        .first;

    // Этап должен быть доступен для тапа — центрируем его на экране,
    // иначе карточку снизу перекрывает панель навигации.
    await Scrollable.ensureVisible(
      tester.element(find.text('Первая книга')),
      alignment: 0.5,
      duration: Duration.zero,
    );
    await tester.pumpAndSettle();

    expect(find.text('Первая книга'), findsOneWidget);
    await tester.tap(find.text('Первая книга'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: card, matching: find.text('Первая книга')),
      findsOneWidget,
    );

    await tester.tap(
      find
          .descendant(of: card, matching: find.byIcon(Icons.circle_outlined))
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Прочитать 12 книг'), findsNothing);
    await _closeApp(tester);
  });

  testWidgets('карточка статистики открывает экран прокачки', (tester) async {
    await _pumpApp(tester, db, prefs);

    final stats = find.text('Быстрая статистика');
    await tester.scrollUntilVisible(
      stats,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Уровень 1 · 0 XP'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.military_tech_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('Прокачка'), findsWidgets);
    expect(find.text('День отдыха / Болею'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('редактор заметок: чекбокс с верхней панели', (tester) async {
    await _pumpApp(tester, db, prefs);

    await tester.tap(find.byIcon(Icons.sticky_note_2_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Идея'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.checklist), findsOneWidget);
    await tester.tap(find.byIcon(Icons.checklist));
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsWidgets);
    await _closeApp(tester);
  });

  testWidgets('виджет графа на главной разворачивается на весь экран', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await GoalRepository(db)
          .addGoal(title: 'Выучить язык', target: 10, unit: 'шт');
      final goalId = (await (db.select(
        db.goals,
      )..where((goal) => goal.deletedAt.isNull())).get()).single.id;
      await TaskRepository(db).addTask('Урок 1', dueDay: null, goalId: goalId);
    });
    prefs.setString(
      'home.layout.v1',
      HomeLayout(order: defaultHomeOrder, hidden: const {}).toRaw(),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const LifeTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    final section = find.text('Граф связей');
    await tester.scrollUntilVisible(
      section,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(section, findsOneWidget);
    await tester.tap(find.byIcon(Icons.open_in_full));
    await tester.pumpAndSettle();

    expect(find.byType(GraphPage), findsOneWidget);
    expect(find.text('Выучить язык'), findsOneWidget);
    expect(find.text('Урок 1'), findsOneWidget);

    // Тап по узлу цели открывает её страницу.
    await tester.tap(find.text('Выучить язык'));
    await tester.pumpAndSettle();
    expect(find.text('Этапы'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('в настройках нет кнопки сброса данных', (tester) async {
    await _pumpApp(tester, db, prefs);

    await tester.tap(find.byIcon(Icons.settings_outlined).last);
    await tester.pumpAndSettle();

    expect(find.text('Настройки'), findsWidgets);
    expect(find.text('Сбросить данные'), findsNothing);
    expect(find.byIcon(Icons.delete_forever_outlined), findsNothing);

    // Раздел «День и прогресс»: тумблер недели разгрузки на месте.
    expect(find.text('Неделя разгрузки автоматически'), findsOneWidget);
    expect(find.text('Считать привычки в прогрессе дня'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('главный фокус: закреплённая задача с подзадачами на ПК', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await TaskRepository(db).addTask(
        'Завершить дизайн-систему',
        dueDay: dayKey(DateTime.now()),
        pinned: true,
        subtasks: [const TaskSubtaskDraft(title: 'Финальный аудит')],
      );
    });
    await _pumpApp(tester, db, prefs, size: const Size(1280, 800));

    expect(find.text('Главный фокус'), findsOneWidget);
    expect(find.text('Финальный аудит'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('пустые состояния целей и привычек: без дубля кнопки', (
    tester,
  ) async {
    final emptyDb = AppDatabase(NativeDatabase.memory());
    addTearDown(emptyDb.close);
    await _pumpApp(tester, emptyDb, prefs, size: const Size(1280, 800));

    await tester.tap(find.byTooltip('Цели'));
    await tester.pumpAndSettle();
    expect(find.text('Новая цель'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.byTooltip('Привычки'));
    await tester.pumpAndSettle();
    expect(find.text('Добавить привычку'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.byTooltip('Задачи'));
    await tester.pumpAndSettle();
    expect(find.text('Новая задача'), findsOneWidget);
    expect(find.byTooltip('Новая задача'), findsNothing);
    await _closeApp(tester);
  });
}
