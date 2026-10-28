import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/data/database/app_database.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.open();
  ref.onDispose(database.close);
  return database;
});
