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
  String get unsavedTitle => 'Unsaved changes';

  @override
  String get unsavedBody =>
      'Leave without saving? What you typed will be lost.';

  @override
  String get unsavedLeave => 'Leave';

  @override
  String get cancel => 'Cancel';

  @override
  String get undo => 'Undo';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String get noteDeleted => 'Note deleted';

  @override
  String get habitDeleted => 'Habit deleted';

  @override
  String get goalDeleted => 'Goal deleted';

  @override
  String get eventDeleted => 'Event deleted';

  @override
  String get saved => 'Saved';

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
  String get habitSlotsTitle => 'Sub-schedule by day';

  @override
  String get habitSlotsHint =>
      'E.g. Monday 15:00 — grammar, Tuesday 18:00 — words.';

  @override
  String get habitSlotTopicHint => 'What to do';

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
  String get syncStaleTitle => 'Sync hasn\'t run for a while';

  @override
  String syncStaleSubtitle(String when) {
    return 'Last successful sync: $when';
  }

  @override
  String get syncNeverSynced => 'never yet';

  @override
  String get syncRetry => 'Sync now';

  @override
  String get syncJustNow => 'just now';

  @override
  String syncAgoHours(int n) {
    return '$n h';
  }

  @override
  String syncAgoDays(int n) {
    return '$n d';
  }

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

  @override
  String get homeFocusHint => 'Focus on what matters';

  @override
  String homeCreateTask(String query) {
    return 'Create task \"$query\"';
  }

  @override
  String get homeSearchHint => 'Search tasks and notes...';

  @override
  String get homeMyGoals => 'My goals';

  @override
  String get homeGoalDefault => 'Keep moving forward';

  @override
  String get homeActivityTitle => 'Activity over 12 weeks';

  @override
  String get homeActivityHintTitle => 'What this map shows';

  @override
  String get homeActivityHintHabits =>
      'Habits: the share of the day\'s plan that is done. Only habits scheduled for that day count — every day or by weekdays. A completed habit counts in full, a counter habit counts proportionally (5 of 10 is half), a frozen day counts as done. “N times a week” habits are not owed on any particular day, but doing one counts as done that day.';

  @override
  String get homeActivityHintTasks =>
      'Tasks: how many you completed that day — 1 gives “Few”, 2 — “Some”, 3 — “Good”, 4 or more — “Lots”.';

  @override
  String get homeActivityHintColor =>
      'The cell takes whichever is higher. Up to 25% — “Few”, up to 50% — “Some”, up to 75% — “Good”, more than 75% — “Lots”.';

  @override
  String get homeActivityHintRest =>
      'Notes, goals, events and check-ins do not affect the color. Days before a habit was added stay empty. With the “Day ends at” setting, night entries count for the previous day.';

  @override
  String get homeWidgetDayProgress => 'Day progress';

  @override
  String get homeWidgetStats => 'Quick stats';

  @override
  String get homeWidgetGraph => 'Relations graph';

  @override
  String get homeWidgetGraphHint =>
      'A compact map of your links. Open it full screen to explore everything.';

  @override
  String get graphEmpty =>
      'No relations yet: link tasks to goals, notes to goals and tasks, or use shared tags and [[...]] mentions.';

  @override
  String get graphHintTitle => 'What the graph shows';

  @override
  String get graphHint1 =>
      'Nodes are goals, tasks, habits, notes and tags. More links — bigger node; main hubs and active goals glow red.';

  @override
  String get graphHint2 =>
      'Lines are bindings (task to goal, note to goal or task), shared tags and [[...]] mentions inside notes.';

  @override
  String get graphHint3 =>
      'Pinch to zoom, drag to pan. Tap a node to open its card.';

  @override
  String get graphExpand => 'Open full screen';

  @override
  String get homeCustomize => 'Customize home screen';

  @override
  String get homeCustomizeHint =>
      'Drag blocks by the handle, use the arrows, or hide what you don\'t need. The order is saved on this device.';

  @override
  String get homeCustomizeDone => 'Done';

  @override
  String get homeHiddenWidgets => 'Hidden blocks';

  @override
  String get homeNoHiddenWidgets => 'All blocks are on';

  @override
  String get settingsRecoveryWeek => 'Automatic recovery week';

  @override
  String get settingsRecoveryWeekHint =>
      'The fifth week of the 35-day cycle — no penalties and a lower norm.';

  @override
  String get homeResetLayout => 'Reset order';

  @override
  String homeHideWidget(String title) {
    return 'Hide “$title”';
  }

  @override
  String homeShowWidget(String title) {
    return 'Show “$title”';
  }

  @override
  String get homeMoveUp => 'Move up';

  @override
  String get homeMoveDown => 'Move down';

  @override
  String get statsWeek => 'This week';

  @override
  String get statsBestStreak => 'Streak';

  @override
  String get statsActiveDays => 'Active days';

  @override
  String get statsGoalsAvg => 'Goals';

  @override
  String get statsLevel => 'Level';

  @override
  String get statsLevel1 => 'Beginner';

  @override
  String get statsLevel2 => 'In rhythm';

  @override
  String get statsLevel3 => 'Consistent';

  @override
  String get statsLevel4 => 'Master';

  @override
  String get statsLevelHintTitle => 'How leveling works';

  @override
  String get statsLevelHint =>
      'XP is earned for completed tasks (10), subtasks (2), habits (5), goal milestones (15) and finished goals (100). Missing must-do habits or overdue tasks removes some XP or spends a discipline shield; total XP never goes below zero. The fifth week of each cycle is a recovery week with no penalties.';

  @override
  String get statsNoData => 'Not much data yet — stats will appear as you go.';

  @override
  String get gamificationTitle => 'Progression';

  @override
  String get gamStatsOpen => 'Progression and achievements';

  @override
  String gamLevelLabel(int level) {
    return 'Level $level';
  }

  @override
  String gamXpToNext(int level, int xp) {
    return 'to level $level: $xp XP';
  }

  @override
  String gamRhythm(int count) {
    return '$count-day rhythm';
  }

  @override
  String get gamShields => 'Discipline shields';

  @override
  String get gamReturnBonus => '×2 XP for coming back';

  @override
  String gamSeasonWeek(int week) {
    return 'Season: week $week of 5';
  }

  @override
  String gamSeasonDay(int day) {
    return 'Day $day of 35';
  }

  @override
  String get gamSeasonHint =>
      'The fifth week of the cycle is a recovery week: no penalties and a lower norm.';

  @override
  String get gamRecovery => 'Recovery week';

  @override
  String get gamRecoveryHint =>
      'No penalties, the norm is lower. Rest and come back strong.';

  @override
  String get gamRestTitle => 'Burnout protection';

  @override
  String get gamRestHint =>
      'Not in shape? Freeze today\'s penalties — no progress is lost.';

  @override
  String get gamRestButton => 'Rest day / Sick';

  @override
  String get gamRestConfirm =>
      'Freeze today\'s penalties? Your progress stays.';

  @override
  String get gamRestActive => 'Today is a rest day, penalties are frozen';

  @override
  String get gamRestUndo => 'Undo';

  @override
  String get gamAchievements => 'Achievements';

  @override
  String get gamUnlocked => 'Unlocked!';

  @override
  String get gamHistory => 'XP history';

  @override
  String get gamNoEvents => 'Nothing yet — get things done to earn XP.';

  @override
  String get achFirstTask => 'First step';

  @override
  String get achFirstTaskDesc => 'First completed task';

  @override
  String get achRhythm7 => 'Weekly rhythm';

  @override
  String get achRhythm7Desc => '7 days in a row with habits';

  @override
  String get achLevel5 => 'Level 5';

  @override
  String get achLevel5Desc => 'Reach level 5';

  @override
  String get achFirstGoal => 'Goal closed';

  @override
  String get achFirstGoalDesc => 'First completed goal';

  @override
  String get achComeback => 'Comeback';

  @override
  String get achComebackDesc => '×2 XP after a 3+ day pause';

  @override
  String get achFirstSeason => 'First season';

  @override
  String get achFirstSeasonDesc => 'Finish a 4-week cycle';

  @override
  String get gamEventTask => 'Task completed';

  @override
  String get gamEventTaskUndo => 'Task reopened';

  @override
  String get gamEventSubtask => 'Subtask completed';

  @override
  String get gamEventSubtaskUndo => 'Subtask reopened';

  @override
  String get gamEventHabit => 'Habit completed';

  @override
  String get gamEventHabitUndo => 'Habit unchecked';

  @override
  String get gamEventMilestone => 'Milestone completed';

  @override
  String get gamEventMilestoneUndo => 'Milestone reopened';

  @override
  String get gamEventGoal => 'Goal completed';

  @override
  String get gamEventGoalUndo => 'Goal reopened';

  @override
  String get gamEventPenalty => 'Penalty for misses';

  @override
  String get gamEventShield => 'Shield saved a penalty';

  @override
  String get gamEventRest => 'Rest day';

  @override
  String get close => 'Close';

  @override
  String get activityLevel0 => 'None';

  @override
  String get activityLevel1 => 'Few';

  @override
  String get activityLevel2 => 'Some';

  @override
  String get activityLevel3 => 'Good';

  @override
  String get activityLevel4 => 'Lots';

  @override
  String homeHabitsCompleted(int count) {
    return 'Habits done: $count';
  }

  @override
  String get homeNoHabitsThatDay => 'No habits were recorded on this day';

  @override
  String get habitStatusNotScheduled => 'Not scheduled';

  @override
  String get habitStatusMissed => 'Not done';

  @override
  String get notesSortLabel => 'Sort';

  @override
  String get notesSortUpdated => 'By updated';

  @override
  String get notesSortCreated => 'By created';

  @override
  String get notesSortTitle => 'By title';

  @override
  String get notesTagAll => 'All tags';

  @override
  String get notesSearchHint => 'Search text and #tags';

  @override
  String get notesNothingFound => 'Nothing found';

  @override
  String tasksSubtasksProgress(int done, int total) {
    return '$done/$total items';
  }

  @override
  String get tasksSubtasksShow => 'Show subtasks';

  @override
  String get tasksSubtasksHide => 'Hide subtasks';

  @override
  String tasksSubtasksSummary(int done, int total, int percent) {
    return '$done of $total done · $percent%';
  }

  @override
  String get taskPin => 'Pin';

  @override
  String get taskUnpin => 'Unpin';

  @override
  String get settingsCustomization => 'Customization';

  @override
  String get settingsCustomizationHint =>
      'Save your own palettes and pick a font';

  @override
  String get settingsCustomPalette => 'Custom palette';

  @override
  String get settingsUseCustomColors => 'Use your own colors';

  @override
  String get settingsColors => 'Colors';

  @override
  String get colorPrimary => 'Primary';

  @override
  String get colorSecondary => 'Secondary';

  @override
  String get colorTertiary => 'Tertiary';

  @override
  String get colorBackground => 'Background';

  @override
  String get settingsResetPalette => 'Reset to built-in';

  @override
  String get settingsMyPalettes => 'My palettes';

  @override
  String get settingsSavePalette => 'Save palette';

  @override
  String get settingsPalettesEmpty =>
      'Saved color and font combinations will appear here';

  @override
  String get settingsFont => 'Font';

  @override
  String get settingsFontSystem => 'System';

  @override
  String get settingsPaletteName => 'Name';

  @override
  String get settingsPaletteNameHint => 'For example, Night forest';

  @override
  String settingsPickColor(String label) {
    return 'Choose $label';
  }

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsRemindersTitle => 'Reminders for tasks and events';

  @override
  String get settingsRemindersSubtitle =>
      '10 minutes before events and in the morning for tasks';

  @override
  String get settingsWeeklyReport => 'Weekly report';

  @override
  String get settingsWeeklyReportHint => 'Sunday evening — how your week went';

  @override
  String get reportTitle => 'Weekly report';

  @override
  String reportBody(int percent, int done) {
    return 'Habits $percent% · $done tasks this week';
  }

  @override
  String get settingsCheckReminders => 'Check reminders';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityLow => 'Low';

  @override
  String get emptyLabel => 'Empty';

  @override
  String calendarTaskLabel(String priority) {
    return 'Task · $priority';
  }

  @override
  String get calendarEventLabel => 'Event';

  @override
  String get calendarEventsLabel => 'Events';

  @override
  String get actionEdit => 'Edit';

  @override
  String get calendarNewEvent => 'New event';

  @override
  String get calendarEditEvent => 'Edit event';

  @override
  String get calendarTimeOptional => 'Time (optional)';

  @override
  String get calendarDescriptionOptional => 'Description (optional)';

  @override
  String get calendarImportance => 'Importance';

  @override
  String get goalEditTitle => 'Edit goal';

  @override
  String get goalReached => 'Goal reached';

  @override
  String get goalNewTitle => 'New goal';

  @override
  String get goalTitleLabel => 'Goal name';

  @override
  String get goalTitleRequired => 'Enter a name';

  @override
  String get goalDescriptionLabel => 'Description / motivation';

  @override
  String get goalTargetLabel => 'Target value';

  @override
  String get goalUnitLabel => 'Unit';

  @override
  String get goalUnitRequired => 'Enter a unit';

  @override
  String get goalPlanTitle => 'Plan and breakdown';

  @override
  String get goalTemplate => 'Goal template';

  @override
  String get goalDue => 'Due date';

  @override
  String get goalClearDue => 'Clear due date';

  @override
  String get goalIcon => 'Icon';

  @override
  String get goalTplMetric => 'Success metric';

  @override
  String get goalTplMetricText => 'How will I know the goal is reached?';

  @override
  String get goalTplSteps => 'Steps for the week';

  @override
  String goalTplStep(int index) {
    return 'Step $index';
  }

  @override
  String get goalTplResources => 'Resources and obstacles';

  @override
  String get goalTplResourcesText => 'What I have and what I need to find';

  @override
  String get goalTargetInvalid => 'Enter a number above zero';

  @override
  String get goalPickDate => 'Pick a date';

  @override
  String get goalsEmpty => 'No goals yet. Add your first one.';

  @override
  String get taskNoDate => 'No date';

  @override
  String get taskEditTitle => 'Edit task';

  @override
  String get taskSaveButton => 'Save task';

  @override
  String get taskTitleRequired => 'Enter a task name';

  @override
  String get taskDetailsLabel => 'Description, links and details';

  @override
  String get taskAddTime => 'Add time';

  @override
  String get taskRemoveDate => 'Remove date';

  @override
  String get taskImportance => 'Importance';

  @override
  String get taskRepeatLabel => 'Repeat';

  @override
  String get taskRepeatNever => 'Never';

  @override
  String get taskRepeatDaily => 'Every day';

  @override
  String get taskRepeat2Days => 'Every 2 days';

  @override
  String get taskRepeatWeekly => 'Every week';

  @override
  String get taskRepeat2Weeks => 'Every 2 weeks';

  @override
  String get taskRepeatMonthly => 'Every month';

  @override
  String get taskTagsLabel => 'Tags, comma separated';

  @override
  String get taskTagsHint => 'work, health, urgent';

  @override
  String get taskPinLabel => 'Pin task';

  @override
  String get taskSubtasks => 'Subtasks';

  @override
  String get taskAddItem => 'Add item';

  @override
  String taskItemHint(int index) {
    return 'Item $index';
  }

  @override
  String get taskRemoveItem => 'Remove item';

  @override
  String get iconLabel => 'Icon';

  @override
  String get noteCategoryNote => 'Note';

  @override
  String get iconSchool => 'School';

  @override
  String get iconWorkout => 'Workout';

  @override
  String get iconWork => 'Work';

  @override
  String get iconPersonal => 'Personal';

  @override
  String get noteTagsLabel => 'Tags';

  @override
  String get noteToolbarTodo => 'Checkbox';

  @override
  String get noteToolbarHeading => 'Heading';

  @override
  String get noteToolbarList => 'List';

  @override
  String get noteToolbarTag => 'Tag';

  @override
  String get noteToolbarLink => 'Link to a goal or task';

  @override
  String get noteTagAdd => 'Add tag';

  @override
  String get noteTagAddHint => 'Tag name';

  @override
  String get noteLinkChoose => 'Link the note';

  @override
  String get noteLinkGoal => 'Goal';

  @override
  String get noteLinkTask => 'Task';

  @override
  String get noteLinkClear => 'Remove the link';

  @override
  String get noteFieldHint => 'Start writing…';

  @override
  String get noteTagsHint => 'study, project, ideas';

  @override
  String noteLinkNotCreated(String title) {
    return 'Note «$title» is not created yet';
  }

  @override
  String get noteLinks => 'Links';

  @override
  String get noteBacklinks => 'Backlinks';

  @override
  String get habitWhyLabel => 'Why this habit and how to do it';

  @override
  String get habitStructureTitle => 'Structure and notes';

  @override
  String get habitItemsTitle => 'Habit items';

  @override
  String habitItemHint(int index) {
    return 'For example: warm-up $index';
  }

  @override
  String get blockText => 'Text';

  @override
  String get blockHeading1 => 'Heading 1';

  @override
  String get blockHeading2 => 'Heading 2';

  @override
  String get blockBullet => 'List';

  @override
  String get blockTodo => 'Checkbox';

  @override
  String get blockHint => 'Write here. [[Links]] and #tags are supported';

  @override
  String get blockSettings => 'Block settings';

  @override
  String get blockMoveUp => 'Move up';

  @override
  String get blockMoveDown => 'Move down';

  @override
  String get blockDelete => 'Delete block';

  @override
  String get notificationTaskToday => 'Task for today';

  @override
  String get notificationEventSoon => 'Event soon';

  @override
  String get notificationEvent => 'Event';

  @override
  String get notificationChannelName => 'Tasks and reminders';

  @override
  String get notificationChannelDescription =>
      'Reminders about tasks and events';

  @override
  String get historyTopHabitsTitle => 'Top habits (30 days)';

  @override
  String get historyTitle => 'History';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyWeekAgo => 'A week ago';

  @override
  String get historyPickDate => 'Pick a date';

  @override
  String historyHabitsLine(int done, int due) {
    return 'Habits: $done of $due';
  }

  @override
  String historyTasksLine(int count) {
    return 'Tasks completed: $count';
  }

  @override
  String historyNotesLine(int count) {
    return 'Notes edited: $count';
  }

  @override
  String historyGoalsLine(int count) {
    return 'Goals updated: $count';
  }

  @override
  String get historyEmpty => 'Nothing was recorded on this day';

  @override
  String get historyComparePrevious => 'Compared to the previous day';

  @override
  String get historyCompareWeek => 'Compared to a week ago';

  @override
  String get historyDiffHabits => 'Habits';

  @override
  String get historyDiffTasks => 'Tasks';

  @override
  String get historyDiffNotes => 'Notes';

  @override
  String get historyDiffGoals => 'Goals';

  @override
  String get historyDoneTasksTitle => 'Completed tasks';

  @override
  String get historyDoneHabitsTitle => 'Completed habits';

  @override
  String get goalCategoryLabel => 'Folder';

  @override
  String get goalCategoryYear => 'Year';

  @override
  String get goalCategoryMonth => 'Month';

  @override
  String get goalCategoryDream => 'Dream';

  @override
  String get noteFolderLabel => 'Folder';

  @override
  String get noteFolderIdeas => 'Ideas';

  @override
  String get noteFolderJournal => 'Journal';

  @override
  String get noteFolderKnowledge => 'Knowledge';

  @override
  String tasksShowDone(int count) {
    return 'Show completed ($count)';
  }

  @override
  String get tasksHideDone => 'Hide completed';

  @override
  String get historyLastDays => 'Last 14 days';

  @override
  String historyDayRow(int done, int due, int tasks, int notes, int goals) {
    return 'Habits $done/$due · Tasks $tasks · Notes $notes · Goals $goals';
  }

  @override
  String get notificationHabitTitle => 'Time for a habit';

  @override
  String get remindMorningTime => 'Morning reminder for tasks';

  @override
  String get remindWeekdays => 'Reminder days';

  @override
  String get remindEventOffset => 'Remind about events';

  @override
  String get remindAtTime => 'At start time';

  @override
  String remindMinutes(int count) {
    return '$count min before';
  }

  @override
  String get remindHour => '1 hour before';

  @override
  String get remindDay => '1 day before';

  @override
  String get remindDefaultLabel => 'Default';

  @override
  String get remindOff => 'Don\'t remind';

  @override
  String get remindLabel => 'Remind';

  @override
  String get habitReminderLabel => 'Reminder';

  @override
  String get habitReminderOff => 'Off';

  @override
  String get syncFull => 'Full resync';

  @override
  String get syncFullHint =>
      'Download all server data again and upload local changes';

  @override
  String get settingsWidgetTitle => 'Home screen widget';

  @override
  String get settingsWidgetHint =>
      'Add the Life Tracker widget to your home screen: long-press the desktop → Widgets. It shows upcoming tasks and habit progress.';

  @override
  String get settingsWidgetRefresh => 'Refresh widget';

  @override
  String get filterAll => 'All';

  @override
  String get goalsFolderEmpty => 'No goals in this folder yet';

  @override
  String get notesFolderEmpty => 'No notes in this folder yet';

  @override
  String get actionDecrease => 'Decrease';

  @override
  String get actionIncrease => 'Increase';

  @override
  String get habitFolderLabel => 'Folder';

  @override
  String get habitFolderHealth => 'Health';

  @override
  String get habitFolderWork => 'Work';

  @override
  String get habitFolderStudy => 'Study';

  @override
  String get habitFolderHome => 'Home';

  @override
  String get habitFolderPersonal => 'Personal';

  @override
  String get habitsFolderEmpty => 'No habits in this folder yet';

  @override
  String get historyChartTitle => 'Last 14 days';

  @override
  String get historyNoPlan => 'Nothing planned for this day';

  @override
  String get historyVsYesterday => 'Compared to yesterday';

  @override
  String get historyVsWeekAgo => 'Compared to a week ago';

  @override
  String historyDaySentence(int done, int total, int percent) {
    return '$done of $total done ($percent%)';
  }

  @override
  String get calendarTimeInvalid => 'Time must be in HH:MM format';

  @override
  String get checkinValueLabel => 'Value for the day';

  @override
  String get checkinHint =>
      'Tap a cell to mark the day done. Long-press to set the value or freeze the day.';

  @override
  String get settingsDataTitle => 'Data';

  @override
  String get settingsDataHint =>
      'Export a full copy of habits, tasks, notes, goals and events to a JSON file. Import merges a backup without overwriting newer local edits.';

  @override
  String get backupExport => 'Export backup';

  @override
  String get backupImport => 'Import from backup';

  @override
  String get backupExported => 'Backup saved';

  @override
  String get backupExportFailed => 'Could not save the backup file';

  @override
  String get backupInvalidFile => 'This file is not a Life Tracker backup';

  @override
  String get backupImportFailed => 'Import failed';

  @override
  String get backupImportTitle => 'Import backup?';

  @override
  String get backupImportHint =>
      'Records from the file will be merged with the existing ones. Newer local edits win.';

  @override
  String backupImported(int count) {
    return 'Imported $count records';
  }

  @override
  String get backupExportCsv => 'Export CSV summary';

  @override
  String get checkinSheetTitle => 'Day check-in';

  @override
  String get checkinMood => 'Mood';

  @override
  String get checkinEnergy => 'Energy';

  @override
  String get checkinSleep => 'Sleep, hours';

  @override
  String get checkinNoteLabel => 'Note for the day';

  @override
  String get checkinNoteHint => 'A couple of words about how the day went';

  @override
  String get checkinHabitsSection => 'Habits of the day';

  @override
  String get settingsDayTitle => 'Day';

  @override
  String get settingsDayEndTitle => 'Day ends at';

  @override
  String get settingsDayEndHint =>
      'Entries made at night before this time count towards the previous logical day.';

  @override
  String get habitsFreezeLimit => 'Freezes per week';

  @override
  String get habitsFreezeLimitHint =>
      'A frozen day does not break a streak. Freeze any day of the current week: long-press it in the habit calendar.';

  @override
  String get reviewTitle => 'This week';

  @override
  String reviewSentence(int done, int due, int tasks) {
    return 'Habits $done/$due, tasks $tasks done';
  }

  @override
  String get reviewBestDay => 'Best day';

  @override
  String get reviewNoData => 'Nothing planned this week yet';

  @override
  String get reviewNoPrev => 'no data';

  @override
  String get heatmapYearTitle => 'Year of days';

  @override
  String get insightsTitle => 'Insights';

  @override
  String insightsNotEnough(int count, int min) {
    return 'Not enough data yet: check-ins for $count of $min days';
  }

  @override
  String get insightsNone => 'No clear patterns in your data yet.';

  @override
  String insightSleepMoodUp(String diff) {
    return 'On longer-sleep days your mood is higher by $diff';
  }

  @override
  String insightSleepMoodDown(String diff) {
    return 'On longer-sleep days your mood is lower by $diff';
  }

  @override
  String insightSleepEnergyUp(String diff) {
    return 'On longer-sleep days your energy is higher by $diff';
  }

  @override
  String insightSleepEnergyDown(String diff) {
    return 'On longer-sleep days your energy is lower by $diff';
  }

  @override
  String insightHabitsMoodUp(String diff) {
    return 'On days with all habits done your mood is higher by $diff';
  }

  @override
  String insightHabitsMoodDown(String diff) {
    return 'On days with all habits done your mood is lower by $diff';
  }

  @override
  String insightHabitsEnergyUp(String diff) {
    return 'On days with all habits done your energy is higher by $diff';
  }

  @override
  String insightHabitsEnergyDown(String diff) {
    return 'On days with all habits done your energy is lower by $diff';
  }

  @override
  String get paletteTitle => 'Quick actions';

  @override
  String get paletteSearchHint => 'Start typing a command...';

  @override
  String get paletteEmpty => 'Nothing found';

  @override
  String get paletteGoTo => 'Go to';

  @override
  String get paletteShortcutHint => 'Ctrl+K';

  @override
  String get settingsSectionDay => 'Day and progress';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionSync => 'Sync';

  @override
  String get settingsSectionData => 'Data and backup';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsIncludeHabits => 'Count habits in day progress';

  @override
  String get settingsIncludeHabitsHint =>
      'Completed habits add to the day percentage along with tasks';

  @override
  String get settingsFocusLimit => 'Day focus limit';

  @override
  String get settingsFocusLimitHint => 'How many tasks the Today list shows';

  @override
  String get settingsPermUnknown => 'Notification permission: unknown';

  @override
  String get settingsPermGranted => 'Notification permission granted';

  @override
  String get settingsPermDenied => 'Notifications are blocked by Android';

  @override
  String get settingsPermHint =>
      'Enable them for Life Tracker in system settings';

  @override
  String get settingsPermRequest => 'Request';

  @override
  String get settingsPermOpen => 'System settings';

  @override
  String get checkinMorning => 'Morning check-in reminder';

  @override
  String get checkinEvening => 'Evening check-in reminder';

  @override
  String get settingsTimeTitle => 'Time';

  @override
  String get settingsQuietHours => 'Quiet hours (Do not disturb)';

  @override
  String get settingsQuietFrom => 'From';

  @override
  String get settingsQuietTo => 'To';

  @override
  String get settingsTestNotification => 'Test notification';

  @override
  String get settingsCompactCards => 'Compact cards';

  @override
  String get settingsGitHub => 'GitHub repository';

  @override
  String get checkinMorningTitle => 'Morning check-in';

  @override
  String get checkinMorningBody => 'Take 15 seconds: mood, energy, sleep';

  @override
  String get checkinEveningTitle => 'Evening check-in';

  @override
  String get checkinEveningBody =>
      'Fill in today\'s check-in before the day is over';

  @override
  String get testNotificationTitle => 'Test notification';

  @override
  String get testNotificationBody =>
      'Reminders work! This is what they look like.';

  @override
  String get remindCustom => 'Custom…';

  @override
  String get remindCustomMinutesLabel => 'Minutes before';

  @override
  String get remindMinutesSuffix => 'min';

  @override
  String get remindAdd => 'Add a reminder';

  @override
  String get remindEmpty => 'No reminders yet';

  @override
  String get remindExactTime => 'At an exact time';

  @override
  String get remindDelete => 'Remove this reminder';

  @override
  String get reminderRepeatLabel => 'Repeat reminder';

  @override
  String get reminderRepeatOnce => 'Once';

  @override
  String get reminderRepeatDaily => 'Daily';

  @override
  String get reminderRepeatWeekdays => 'Weekdays';

  @override
  String get reminderRepeatWeekends => 'Weekends';

  @override
  String get reminderRepeatDays => 'Days of week';

  @override
  String get reminderRepeatInterval => 'Custom interval';

  @override
  String get reminderIntervalLabel => 'Repeat every (minutes)';

  @override
  String get taskGoalLabel => 'Goal';

  @override
  String get taskGoalNone => 'No goal';

  @override
  String get tasksCarryOver => 'Move unfinished to today';

  @override
  String get tasksCarryOverEmpty => 'No overdue tasks';

  @override
  String tasksCarriedOver(int count) {
    return 'Moved $count tasks to today';
  }

  @override
  String get tasksSearchHint => 'Search tasks';

  @override
  String get goalsSearchHint => 'Search goals';

  @override
  String get habitDifficultyMin => 'Min';

  @override
  String get habitDifficultyNorm => 'Norm';

  @override
  String get habitDifficultyMax => 'Max';

  @override
  String get habitDifficultyLabel => 'Difficulty';

  @override
  String get habitDifficultyHint =>
      'Min — easier day, Norm — regular target, Max — stretch day';

  @override
  String get habitMinTargetLabel => 'Minimum';

  @override
  String get habitMaxTargetLabel => 'Maximum';

  @override
  String get habitDifficultyInvalid => 'Keep the order: Min ≤ Norm ≤ Max';

  @override
  String get homeMainFocus => 'Main focus';

  @override
  String get homeSearchCommandsHint => 'Search, commands (Ctrl+K)...';

  @override
  String homeSeasonWeek(int season, int week) {
    return 'Season $season • Week $week';
  }

  @override
  String get homeRecoveryWeek => 'Recovery week';

  @override
  String get remindEnable => 'Enable reminder';

  @override
  String get remindDisable => 'Disable reminder';

  @override
  String get goalArchive => 'Archive';

  @override
  String goalLinkedTasks(int count) {
    return 'Linked tasks: $count';
  }

  @override
  String get goalMilestones => 'Milestones';

  @override
  String goalMilestonesProgress(int done, int total) {
    return 'Milestones: $done of $total';
  }

  @override
  String goalMilestonesMore(int count) {
    return '$count more';
  }

  @override
  String get goalMarkDone => 'Mark the goal as done';

  @override
  String get goalMarkNotDone => 'Reopen the goal';

  @override
  String get goalMilestoneOverdue => 'Overdue';

  @override
  String get goalMilestoneDueToday => 'Due today';

  @override
  String get goalMilestonePending => 'In progress';

  @override
  String get goalMilestoneDate => 'Milestone date';

  @override
  String get goalMilestoneClearDate => 'Clear the date';

  @override
  String get goalNoMilestones =>
      'No milestones yet — add steps to the goal plan.';

  @override
  String get goalDeletedOpen => 'The goal was deleted';

  @override
  String get noteToTask => 'Create task';

  @override
  String get noteTaskCreated => 'Task created from note';
}
