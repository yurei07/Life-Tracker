import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:life_tracker/app.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/widget/status_dump.dart';
import 'package:life_tracker/widget/widget_window.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Headless-режим для панелей: --status-json [файл] / --status-svg [файл].
  final dumpRequested = args.any(
    (arg) => arg == '--status-json' || arg == '--status-svg',
  );
  if (dumpRequested) {
    await runStatusDump(args);
    exit(0);
  }

  await initializeDateFormatting();
  final prefs = await SharedPreferences.getInstance();
  final isWidget = args.contains('--widget');
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: isWidget ? const WidgetWindowApp() : const LifeTrackerApp(),
    ),
  );
}
