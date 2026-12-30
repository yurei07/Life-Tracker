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
import 'package:life_tracker/features/calendar/data/calendar_repository.dart';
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
    await CalendarRepository(db).addEvent(
      title: 'Встреча',
      date: today,
      time: '10:00',
    );
    await TaskRepository(db).addTask('Позвонить', dueDay: today);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('ПК: календарь split-view — месяц слева, повестка дня справа', (
    tester,
  ) async {
    await _pumpApp(tester, db, prefs, size: const Size(1280, 800));
    await tester.tap(find.byTooltip('Календарь'));
    await tester.pumpAndSettle();

    expect(find.text('События'), findsOneWidget);
    expect(find.text('Встреча'), findsOneWidget);
    expect(find.text('Позвонить'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Новое событие'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('мобильный: календарь одной колонкой с FAB', (tester) async {
    await _pumpApp(tester, db, prefs);
    await tester.tap(find.byTooltip('Календарь'));
    await tester.pumpAndSettle();

    expect(find.text('События'), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Встреча'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Встреча'), findsOneWidget);
    await _closeApp(tester);
  });
}