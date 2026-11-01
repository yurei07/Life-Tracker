import 'package:life_tracker/data/database/app_database.dart';

const habitFolders = ['health', 'work', 'study', 'home', 'personal'];

String habitFolderOf(Habit habit) =>
    habitFolders.contains(habit.folder) ? habit.folder : 'personal';
