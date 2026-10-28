// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Life Tracker';

  @override
  String get navToday => 'Today';

  @override
  String get navHabits => 'Habits';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navGoals => 'Goals';

  @override
  String get navSettings => 'Settings';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get todayEmpty => 'No habits for today.';

  @override
  String get todayAddHabit => 'Add a habit';

  @override
  String todayProgress(int done, int total) {
    return 'Done $done of $total';
  }

  @override
  String get todayAllDone => 'All done for today. Nice work!';

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsEmpty => 'No habits yet. Create your first one.';

  @override
  String get newHabit => 'New habit';

  @override
  String get habitNewTitle => 'New habit';

  @override
  String get habitEditTitle => 'Edit habit';

  @override
  String get habitNameLabel => 'Name';

  @override
  String get habitNameRequired => 'Enter a name';

  @override
  String get habitTypeLabel => 'Type';

  @override
  String get habitTypeCheck => 'Yes / No';

  @override
  String get habitTypeCount => 'Number';

  @override
  String get habitTargetLabel => 'Daily target';

  @override
  String get habitTargetInvalid => 'Enter a number above 0';

  @override
  String get habitUnitLabel => 'Unit (optional)';

  @override
  String get habitUnitHint => 'pages, glasses, km';

  @override
  String get habitScheduleLabel => 'Schedule';

  @override
  String get scheduleDaily => 'Every day';

  @override
  String get scheduleWeekdays => 'Certain days';

  @override
  String get scheduleWeekly => 'Several times a week';

  @override
  String get habitWeekdaysRequired => 'Pick at least one day';

  @override
  String habitTimesPerWeekLabel(int count) {
    return 'Times per week: $count';
  }

  @override
  String get habitColorLabel => 'Color';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String scheduleSummaryWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times a week',
      one: '$count time a week',
    );
    return '$_temp0';
  }

  @override
  String get statStreak => 'Streak';

  @override
  String get statBest => 'Best';

  @override
  String get statRate => 'Last 30 days';

  @override
  String get statThisWeek => 'This week';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String streakWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '$count week',
    );
    return '$_temp0';
  }

  @override
  String weekProgress(int done, int total) {
    return '$done of $total this week';
  }

  @override
  String get actionMarkDone => 'Mark as done';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionFreeze => 'Freeze today';

  @override
  String get actionUnfreeze => 'Remove freeze';

  @override
  String get freezeHint => 'One freeze per week keeps your streak alive.';

  @override
  String get freezeUsed => 'This week\'s freeze is already used.';

  @override
  String get calendarTitle => 'Last 12 weeks';

  @override
  String get legendDone => 'Done';

  @override
  String get legendFrozen => 'Frozen';

  @override
  String get legendMissed => 'Missed';

  @override
  String get deleteHabitTitle => 'Delete this habit?';

  @override
  String get deleteHabitBody => 'Its history will be hidden too.';

  @override
  String get tasksComingSoon => 'Tasks come in the next stage.';

  @override
  String get goalsComingSoon => 'Goals come in the next stage.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsPalette => 'Palette';

  @override
  String get settingsPaletteHint =>
      'Same colors as your Noctalia shell. Dark and light versions switch with the theme.';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsSync => 'Sync';

  @override
  String get syncServerLabel => 'Server address';

  @override
  String get syncTokenLabel => 'Token';

  @override
  String get syncIntervalLabel => 'Auto-sync every';

  @override
  String get syncManual => 'Manual';

  @override
  String get syncMin5 => '5 min';

  @override
  String get syncMin15 => '15 min';

  @override
  String get syncHour1 => '1 hour';

  @override
  String get syncOnStart => 'Sync on launch and when returning to the app';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncIdle => 'Not synced yet';

  @override
  String get syncRunning => 'Syncing...';

  @override
  String syncOk(String time, int sent, int received) {
    return 'Last sync $time: sent $sent, received $received';
  }

  @override
  String get syncSaved => 'Settings saved';

  @override
  String get syncErrorNotConfigured => 'Enter the server address and token.';

  @override
  String get syncErrorBadUrl =>
      'The address must start with http:// or https://';

  @override
  String get syncErrorNetwork =>
      'No connection to the server. Check Tailscale and the address.';

  @override
  String get syncErrorUnauthorized => 'Wrong token.';

  @override
  String get syncErrorServer => 'The server returned an error.';

  @override
  String get syncErrorUnknown => 'Something went wrong.';

  @override
  String get settingsNextStage =>
      'Export, import and reminders come in the next stage.';

  @override
  String get navNotes => 'Notes';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingDay => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get greetingNight => 'Good night';

  @override
  String get homeSubtitle => 'Here is how your day is going';

  @override
  String get homeHabits => 'Habits for today';

  @override
  String get homeTasks => 'Things to do today';

  @override
  String get homeNotes => 'Recent notes';

  @override
  String get homeHabitsEmpty => 'No habits for today';

  @override
  String get homeTasksEmpty => 'Nothing to do today';

  @override
  String get homeNotesEmpty => 'No notes yet';

  @override
  String get homeViewAll => 'All';

  @override
  String homePercent(int value) {
    return '$value%';
  }

  @override
  String homeHabitsSummary(int done, int total) {
    return 'Habits · $done/$total';
  }

  @override
  String homeTasksSummary(int done, int total) {
    return 'Tasks · $done/$total';
  }

  @override
  String get homeAllDone => 'Everything is done for today. Enjoy your evening!';

  @override
  String get homeNothingToday => 'Nothing planned for today';

  @override
  String get homeQuickAdd => 'What needs to be done?';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get tasksEmpty => 'No tasks yet. Add your first one.';

  @override
  String get tasksFilterAll => 'All';

  @override
  String get tasksFilterToday => 'Today';

  @override
  String get tasksAdd => 'New task';

  @override
  String get tasksQuickHint => 'Add a task';

  @override
  String get tasksDueToday => 'Today';

  @override
  String get tasksDueTomorrow => 'Tomorrow';

  @override
  String get tasksNoDue => 'No due date';

  @override
  String get tasksOverdue => 'Overdue';

  @override
  String get tasksSectionDone => 'Completed';

  @override
  String get taskTitleLabel => 'Title';

  @override
  String get taskTitleHint => 'For example, call the clinic';

  @override
  String get taskDueLabel => 'Due date';

  @override
  String get taskDeleteTitle => 'Delete this task?';

  @override
  String get taskDeleteBody => 'The task will disappear from all devices.';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesEmpty => 'No notes yet. Write down a thought or add a photo.';

  @override
  String get noteNewTitle => 'New note';

  @override
  String get noteEditTitle => 'Note';

  @override
  String get noteTitleLabel => 'Title';

  @override
  String get noteTitleHint => 'What is it about?';

  @override
  String get noteBodyLabel => 'Text';

  @override
  String get noteBodyHint => 'Write down a thought...';

  @override
  String get noteAddPhoto => 'Add photo';

  @override
  String get noteChangePhoto => 'Change photo';

  @override
  String get noteRemovePhoto => 'Remove photo';

  @override
  String get notePhotoUnavailable => 'Photo unavailable';

  @override
  String notePhotoUploadFailed(String error) {
    return 'Could not upload the photo: $error';
  }

  @override
  String get noteSaveWithoutPhoto => 'Save without photo';

  @override
  String get noteDeleteTitle => 'Delete this note?';

  @override
  String get noteDeleteBody =>
      'The note and its photo will disappear from all devices.';

  @override
  String get noteEmptyError => 'Add a title or some text';

  @override
  String get noteSaved => 'Note saved';

  @override
  String get noteWithoutTitle => 'Untitled';

  @override
  String get notePhotoNeedsSync =>
      'To store the photo on the server, fill in the address and token in sync settings.';
}
