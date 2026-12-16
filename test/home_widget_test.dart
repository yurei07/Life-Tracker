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
import 'package:life_tracker/features/notes/data/note_repository.dart';
import 'package:life_tracker/features/tasks/data/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('главная показывает привычки, дела и заметки на телефоне', (
    tester,
  ) async {
    await _pumpApp(tester, db, prefs);

    expect(find.text('Привычки на сегодня'), findsOneWidget);
    // Секция целей теперь показывается и в пустом виде, поэтому «Дела
    // на сегодня» уходит ниже первого экрана — доскролливаем.
    await tester.scrollUntilVisible(
      find.text('Дела на сегодня'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Дела на сегодня'), findsOneWidget);
    expect(find.text('Позвонить в клинику'), findsOneWidget);
    expect(find.text('Дела · 1/2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Последние заметки'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Последние заметки'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Идея'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Идея'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('главная не ломается на широком экране', (tester) async {
    await _pumpApp(tester, db, prefs, size: const Size(1280, 800));

    expect(find.text('Привычки на сегодня'), findsOneWidget);
    expect(find.text('Дела на сегодня'), findsOneWidget);
    expect(find.text('Читать'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Последние заметки'),

      200,

      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Последние заметки'), findsOneWidget);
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

  testWidgets('в настройках нет кнопки сброса данных', (tester) async {
    await _pumpApp(tester, db, prefs);

    await tester.tap(find.byIcon(Icons.settings_outlined).last);
    await tester.pumpAndSettle();

    expect(find.text('Настройки'), findsWidgets);
    expect(find.text('Сбросить данные'), findsNothing);
    expect(find.byIcon(Icons.delete_forever_outlined), findsNothing);
    await _closeApp(tester);
  });
}
