import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Life Tracker'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get navHabits;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get navGoals;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @unsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedTitle;

  /// No description provided for @unsavedBody.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving? What you typed will be lost.'**
  String get unsavedBody;

  /// No description provided for @unsavedLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get unsavedLeave;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeleted;

  /// No description provided for @noteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get noteDeleted;

  /// No description provided for @habitDeleted.
  ///
  /// In en, this message translates to:
  /// **'Habit deleted'**
  String get habitDeleted;

  /// No description provided for @goalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Goal deleted'**
  String get goalDeleted;

  /// No description provided for @eventDeleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted'**
  String get eventDeleted;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @todayEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits for today.'**
  String get todayEmpty;

  /// No description provided for @todayAddHabit.
  ///
  /// In en, this message translates to:
  /// **'Add a habit'**
  String get todayAddHabit;

  /// No description provided for @todayProgress.
  ///
  /// In en, this message translates to:
  /// **'Done {done} of {total}'**
  String todayProgress(int done, int total);

  /// No description provided for @todayAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done for today. Nice work!'**
  String get todayAllDone;

  /// No description provided for @habitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get habitsTitle;

  /// No description provided for @habitsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits yet. Create your first one.'**
  String get habitsEmpty;

  /// No description provided for @newHabit.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get newHabit;

  /// No description provided for @habitNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get habitNewTitle;

  /// No description provided for @habitEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit habit'**
  String get habitEditTitle;

  /// No description provided for @habitNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get habitNameLabel;

  /// No description provided for @habitNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get habitNameRequired;

  /// No description provided for @habitTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get habitTypeLabel;

  /// No description provided for @habitTypeCheck.
  ///
  /// In en, this message translates to:
  /// **'Yes / No'**
  String get habitTypeCheck;

  /// No description provided for @habitTypeCount.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get habitTypeCount;

  /// No description provided for @habitTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get habitTargetLabel;

  /// No description provided for @habitTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above 0'**
  String get habitTargetInvalid;

  /// No description provided for @habitUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit (optional)'**
  String get habitUnitLabel;

  /// No description provided for @habitUnitHint.
  ///
  /// In en, this message translates to:
  /// **'pages, glasses, km'**
  String get habitUnitHint;

  /// No description provided for @habitScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get habitScheduleLabel;

  /// No description provided for @scheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get scheduleDaily;

  /// No description provided for @scheduleWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Certain days'**
  String get scheduleWeekdays;

  /// No description provided for @scheduleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Several times a week'**
  String get scheduleWeekly;

  /// No description provided for @habitSlotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sub-schedule by day'**
  String get habitSlotsTitle;

  /// No description provided for @habitSlotsHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Monday 15:00 — grammar, Tuesday 18:00 — words.'**
  String get habitSlotsHint;

  /// No description provided for @habitSlotTopicHint.
  ///
  /// In en, this message translates to:
  /// **'What to do'**
  String get habitSlotTopicHint;

  /// No description provided for @habitWeekdaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one day'**
  String get habitWeekdaysRequired;

  /// No description provided for @habitTimesPerWeekLabel.
  ///
  /// In en, this message translates to:
  /// **'Times per week: {count}'**
  String habitTimesPerWeekLabel(int count);

  /// No description provided for @habitColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get habitColorLabel;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySun;

  /// No description provided for @scheduleSummaryWeekly.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} time a week} other{{count} times a week}}'**
  String scheduleSummaryWeekly(int count);

  /// No description provided for @statStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get statStreak;

  /// No description provided for @statBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get statBest;

  /// No description provided for @statRate.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get statRate;

  /// No description provided for @statThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get statThisWeek;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day} other{{count} days}}'**
  String streakDays(int count);

  /// No description provided for @streakWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} week} other{{count} weeks}}'**
  String streakWeeks(int count);

  /// No description provided for @weekProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} this week'**
  String weekProgress(int done, int total);

  /// No description provided for @actionMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get actionMarkDone;

  /// No description provided for @actionUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get actionUndo;

  /// No description provided for @actionFreeze.
  ///
  /// In en, this message translates to:
  /// **'Freeze today'**
  String get actionFreeze;

  /// No description provided for @actionUnfreeze.
  ///
  /// In en, this message translates to:
  /// **'Remove freeze'**
  String get actionUnfreeze;

  /// No description provided for @freezeHint.
  ///
  /// In en, this message translates to:
  /// **'One freeze per week keeps your streak alive.'**
  String get freezeHint;

  /// No description provided for @freezeUsed.
  ///
  /// In en, this message translates to:
  /// **'This week\'s freeze is already used.'**
  String get freezeUsed;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Last 12 weeks'**
  String get calendarTitle;

  /// No description provided for @legendDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get legendDone;

  /// No description provided for @legendFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get legendFrozen;

  /// No description provided for @legendMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get legendMissed;

  /// No description provided for @deleteHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this habit?'**
  String get deleteHabitTitle;

  /// No description provided for @deleteHabitBody.
  ///
  /// In en, this message translates to:
  /// **'Its history will be hidden too.'**
  String get deleteHabitBody;

  /// No description provided for @tasksComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Tasks come in the next stage.'**
  String get tasksComingSoon;

  /// No description provided for @goalsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Goals come in the next stage.'**
  String get goalsComingSoon;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsPalette.
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get settingsPalette;

  /// No description provided for @settingsPaletteHint.
  ///
  /// In en, this message translates to:
  /// **'Same colors as your Noctalia shell. Dark and light versions switch with the theme.'**
  String get settingsPaletteHint;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsSync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get settingsSync;

  /// No description provided for @syncServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get syncServerLabel;

  /// No description provided for @syncTokenLabel.
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get syncTokenLabel;

  /// No description provided for @syncIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync every'**
  String get syncIntervalLabel;

  /// No description provided for @syncManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get syncManual;

  /// No description provided for @syncMin5.
  ///
  /// In en, this message translates to:
  /// **'5 min'**
  String get syncMin5;

  /// No description provided for @syncMin15.
  ///
  /// In en, this message translates to:
  /// **'15 min'**
  String get syncMin15;

  /// No description provided for @syncHour1.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get syncHour1;

  /// No description provided for @syncOnStart.
  ///
  /// In en, this message translates to:
  /// **'Sync on launch and when returning to the app'**
  String get syncOnStart;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncIdle.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncIdle;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncRunning;

  /// No description provided for @syncOk.
  ///
  /// In en, this message translates to:
  /// **'Last sync {time}: sent {sent}, received {received}'**
  String syncOk(String time, int sent, int received);

  /// No description provided for @syncSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get syncSaved;

  /// No description provided for @syncErrorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Enter the server address and token.'**
  String get syncErrorNotConfigured;

  /// No description provided for @syncErrorBadUrl.
  ///
  /// In en, this message translates to:
  /// **'The address must start with http:// or https://'**
  String get syncErrorBadUrl;

  /// No description provided for @syncErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. Check Tailscale and the address.'**
  String get syncErrorNetwork;

  /// No description provided for @syncErrorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Wrong token.'**
  String get syncErrorUnauthorized;

  /// No description provided for @syncErrorServer.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error.'**
  String get syncErrorServer;

  /// No description provided for @syncErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get syncErrorUnknown;

  /// No description provided for @syncStaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync hasn\'t run for a while'**
  String get syncStaleTitle;

  /// No description provided for @syncStaleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Last successful sync: {when}'**
  String syncStaleSubtitle(String when);

  /// No description provided for @syncNeverSynced.
  ///
  /// In en, this message translates to:
  /// **'never yet'**
  String get syncNeverSynced;

  /// No description provided for @syncRetry.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncRetry;

  /// No description provided for @syncJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get syncJustNow;

  /// No description provided for @syncAgoHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h'**
  String syncAgoHours(int n);

  /// No description provided for @syncAgoDays.
  ///
  /// In en, this message translates to:
  /// **'{n} d'**
  String syncAgoDays(int n);

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingDay.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingDay;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @greetingNight.
  ///
  /// In en, this message translates to:
  /// **'Good night'**
  String get greetingNight;

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Here is how your day is going'**
  String get homeSubtitle;

  /// No description provided for @homeHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits for today'**
  String get homeHabits;

  /// No description provided for @homeTasks.
  ///
  /// In en, this message translates to:
  /// **'Things to do today'**
  String get homeTasks;

  /// No description provided for @homeNotes.
  ///
  /// In en, this message translates to:
  /// **'Recent notes'**
  String get homeNotes;

  /// No description provided for @homeHabitsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits for today'**
  String get homeHabitsEmpty;

  /// No description provided for @homeTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do today'**
  String get homeTasksEmpty;

  /// No description provided for @homeNotesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get homeNotesEmpty;

  /// No description provided for @homeViewAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeViewAll;

  /// No description provided for @homePercent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String homePercent(int value);

  /// No description provided for @homeHabitsSummary.
  ///
  /// In en, this message translates to:
  /// **'Habits · {done}/{total}'**
  String homeHabitsSummary(int done, int total);

  /// No description provided for @homeTasksSummary.
  ///
  /// In en, this message translates to:
  /// **'Tasks · {done}/{total}'**
  String homeTasksSummary(int done, int total);

  /// No description provided for @homeAllDone.
  ///
  /// In en, this message translates to:
  /// **'Everything is done for today. Enjoy your evening!'**
  String get homeAllDone;

  /// No description provided for @homeNothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for today'**
  String get homeNothingToday;

  /// No description provided for @homeQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'What needs to be done?'**
  String get homeQuickAdd;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @tasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet. Add your first one.'**
  String get tasksEmpty;

  /// No description provided for @tasksFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasksFilterAll;

  /// No description provided for @tasksFilterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasksFilterToday;

  /// No description provided for @tasksAdd.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get tasksAdd;

  /// No description provided for @tasksQuickHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get tasksQuickHint;

  /// No description provided for @tasksDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasksDueToday;

  /// No description provided for @tasksDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasksDueTomorrow;

  /// No description provided for @tasksNoDue.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get tasksNoDue;

  /// No description provided for @tasksOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get tasksOverdue;

  /// No description provided for @tasksSectionDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tasksSectionDone;

  /// No description provided for @taskTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitleLabel;

  /// No description provided for @taskTitleHint.
  ///
  /// In en, this message translates to:
  /// **'For example, call the clinic'**
  String get taskTitleHint;

  /// No description provided for @taskDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get taskDueLabel;

  /// No description provided for @taskDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get taskDeleteTitle;

  /// No description provided for @taskDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The task will disappear from all devices.'**
  String get taskDeleteBody;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Write down a thought or add a photo.'**
  String get notesEmpty;

  /// No description provided for @noteNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get noteNewTitle;

  /// No description provided for @noteEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteEditTitle;

  /// No description provided for @noteTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteTitleLabel;

  /// No description provided for @noteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get noteTitleHint;

  /// No description provided for @noteBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get noteBodyLabel;

  /// No description provided for @noteBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write down a thought...'**
  String get noteBodyHint;

  /// No description provided for @noteAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get noteAddPhoto;

  /// No description provided for @noteChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get noteChangePhoto;

  /// No description provided for @noteRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get noteRemovePhoto;

  /// No description provided for @notePhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get notePhotoUnavailable;

  /// No description provided for @notePhotoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not upload the photo: {error}'**
  String notePhotoUploadFailed(String error);

  /// No description provided for @noteSaveWithoutPhoto.
  ///
  /// In en, this message translates to:
  /// **'Save without photo'**
  String get noteSaveWithoutPhoto;

  /// No description provided for @noteDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this note?'**
  String get noteDeleteTitle;

  /// No description provided for @noteDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The note and its photo will disappear from all devices.'**
  String get noteDeleteBody;

  /// No description provided for @noteEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Add a title or some text'**
  String get noteEmptyError;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get noteSaved;

  /// No description provided for @noteWithoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get noteWithoutTitle;

  /// No description provided for @notePhotoNeedsSync.
  ///
  /// In en, this message translates to:
  /// **'To store the photo on the server, fill in the address and token in sync settings.'**
  String get notePhotoNeedsSync;

  /// No description provided for @homeFocusHint.
  ///
  /// In en, this message translates to:
  /// **'Focus on what matters'**
  String get homeFocusHint;

  /// No description provided for @homeCreateTask.
  ///
  /// In en, this message translates to:
  /// **'Create task \"{query}\"'**
  String homeCreateTask(String query);

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks and notes...'**
  String get homeSearchHint;

  /// No description provided for @homeMyGoals.
  ///
  /// In en, this message translates to:
  /// **'My goals'**
  String get homeMyGoals;

  /// No description provided for @homeGoalDefault.
  ///
  /// In en, this message translates to:
  /// **'Keep moving forward'**
  String get homeGoalDefault;

  /// No description provided for @homeActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity over 12 weeks'**
  String get homeActivityTitle;

  /// No description provided for @homeActivityHintTitle.
  ///
  /// In en, this message translates to:
  /// **'What this map shows'**
  String get homeActivityHintTitle;

  /// No description provided for @homeActivityHintHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits: the share of the day\'s plan that is done. Only habits scheduled for that day count — every day or by weekdays. A completed habit counts in full, a counter habit counts proportionally (5 of 10 is half), a frozen day counts as done. “N times a week” habits are not owed on any particular day, but doing one counts as done that day.'**
  String get homeActivityHintHabits;

  /// No description provided for @homeActivityHintTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks: how many you completed that day — 1 gives “Few”, 2 — “Some”, 3 — “Good”, 4 or more — “Lots”.'**
  String get homeActivityHintTasks;

  /// No description provided for @homeActivityHintColor.
  ///
  /// In en, this message translates to:
  /// **'The cell takes whichever is higher. Up to 25% — “Few”, up to 50% — “Some”, up to 75% — “Good”, more than 75% — “Lots”.'**
  String get homeActivityHintColor;

  /// No description provided for @homeActivityHintRest.
  ///
  /// In en, this message translates to:
  /// **'Notes, goals, events and check-ins do not affect the color. Days before a habit was added stay empty. With the “Day ends at” setting, night entries count for the previous day.'**
  String get homeActivityHintRest;

  /// No description provided for @homeWidgetDayProgress.
  ///
  /// In en, this message translates to:
  /// **'Day progress'**
  String get homeWidgetDayProgress;

  /// No description provided for @homeWidgetStats.
  ///
  /// In en, this message translates to:
  /// **'Quick stats'**
  String get homeWidgetStats;

  /// No description provided for @homeWidgetGraph.
  ///
  /// In en, this message translates to:
  /// **'Relations graph'**
  String get homeWidgetGraph;

  /// No description provided for @homeWidgetGraphHint.
  ///
  /// In en, this message translates to:
  /// **'A compact map of your links. Open it full screen to explore everything.'**
  String get homeWidgetGraphHint;

  /// No description provided for @graphEmpty.
  ///
  /// In en, this message translates to:
  /// **'No relations yet: link tasks to goals, notes to goals and tasks, or use shared tags and [[...]] mentions.'**
  String get graphEmpty;

  /// No description provided for @graphHintTitle.
  ///
  /// In en, this message translates to:
  /// **'What the graph shows'**
  String get graphHintTitle;

  /// No description provided for @graphHint1.
  ///
  /// In en, this message translates to:
  /// **'Nodes are goals, tasks, habits, notes and tags. More links — bigger node; main hubs and active goals glow red.'**
  String get graphHint1;

  /// No description provided for @graphHint2.
  ///
  /// In en, this message translates to:
  /// **'Lines are bindings (task to goal, note to goal or task), shared tags and [[...]] mentions inside notes.'**
  String get graphHint2;

  /// No description provided for @graphHint3.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom, drag to pan. Tap a node to open its card.'**
  String get graphHint3;

  /// No description provided for @graphExpand.
  ///
  /// In en, this message translates to:
  /// **'Open full screen'**
  String get graphExpand;

  /// No description provided for @homeCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize home screen'**
  String get homeCustomize;

  /// No description provided for @homeCustomizeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag blocks by the handle, use the arrows, or hide what you don\'t need. The order is saved on this device.'**
  String get homeCustomizeHint;

  /// No description provided for @homeCustomizeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get homeCustomizeDone;

  /// No description provided for @homeHiddenWidgets.
  ///
  /// In en, this message translates to:
  /// **'Hidden blocks'**
  String get homeHiddenWidgets;

  /// No description provided for @homeNoHiddenWidgets.
  ///
  /// In en, this message translates to:
  /// **'All blocks are on'**
  String get homeNoHiddenWidgets;

  /// No description provided for @settingsRecoveryWeek.
  ///
  /// In en, this message translates to:
  /// **'Automatic recovery week'**
  String get settingsRecoveryWeek;

  /// No description provided for @settingsRecoveryWeekHint.
  ///
  /// In en, this message translates to:
  /// **'The fifth week of the 35-day cycle — no penalties and a lower norm.'**
  String get settingsRecoveryWeekHint;

  /// No description provided for @homeResetLayout.
  ///
  /// In en, this message translates to:
  /// **'Reset order'**
  String get homeResetLayout;

  /// No description provided for @homeHideWidget.
  ///
  /// In en, this message translates to:
  /// **'Hide “{title}”'**
  String homeHideWidget(String title);

  /// No description provided for @homeShowWidget.
  ///
  /// In en, this message translates to:
  /// **'Show “{title}”'**
  String homeShowWidget(String title);

  /// No description provided for @homeMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get homeMoveUp;

  /// No description provided for @homeMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get homeMoveDown;

  /// No description provided for @statsWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get statsWeek;

  /// No description provided for @statsBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get statsBestStreak;

  /// No description provided for @statsActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get statsActiveDays;

  /// No description provided for @statsGoalsAvg.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get statsGoalsAvg;

  /// No description provided for @statsLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get statsLevel;

  /// No description provided for @statsLevel1.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get statsLevel1;

  /// No description provided for @statsLevel2.
  ///
  /// In en, this message translates to:
  /// **'In rhythm'**
  String get statsLevel2;

  /// No description provided for @statsLevel3.
  ///
  /// In en, this message translates to:
  /// **'Consistent'**
  String get statsLevel3;

  /// No description provided for @statsLevel4.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get statsLevel4;

  /// No description provided for @statsLevelHintTitle.
  ///
  /// In en, this message translates to:
  /// **'How leveling works'**
  String get statsLevelHintTitle;

  /// No description provided for @statsLevelHint.
  ///
  /// In en, this message translates to:
  /// **'XP is earned for completed tasks (10), subtasks (2), habits (5), goal milestones (15) and finished goals (100). Missing must-do habits or overdue tasks removes some XP or spends a discipline shield; total XP never goes below zero. The fifth week of each cycle is a recovery week with no penalties.'**
  String get statsLevelHint;

  /// No description provided for @statsNoData.
  ///
  /// In en, this message translates to:
  /// **'Not much data yet — stats will appear as you go.'**
  String get statsNoData;

  /// No description provided for @gamificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Progression'**
  String get gamificationTitle;

  /// No description provided for @gamStatsOpen.
  ///
  /// In en, this message translates to:
  /// **'Progression and achievements'**
  String get gamStatsOpen;

  /// No description provided for @gamLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String gamLevelLabel(int level);

  /// No description provided for @gamXpToNext.
  ///
  /// In en, this message translates to:
  /// **'to level {level}: {xp} XP'**
  String gamXpToNext(int level, int xp);

  /// No description provided for @gamRhythm.
  ///
  /// In en, this message translates to:
  /// **'{count}-day rhythm'**
  String gamRhythm(int count);

  /// No description provided for @gamShields.
  ///
  /// In en, this message translates to:
  /// **'Discipline shields'**
  String get gamShields;

  /// No description provided for @gamReturnBonus.
  ///
  /// In en, this message translates to:
  /// **'×2 XP for coming back'**
  String get gamReturnBonus;

  /// No description provided for @gamSeasonWeek.
  ///
  /// In en, this message translates to:
  /// **'Season: week {week} of 5'**
  String gamSeasonWeek(int week);

  /// No description provided for @gamSeasonDay.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of 35'**
  String gamSeasonDay(int day);

  /// No description provided for @gamSeasonHint.
  ///
  /// In en, this message translates to:
  /// **'The fifth week of the cycle is a recovery week: no penalties and a lower norm.'**
  String get gamSeasonHint;

  /// No description provided for @gamRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery week'**
  String get gamRecovery;

  /// No description provided for @gamRecoveryHint.
  ///
  /// In en, this message translates to:
  /// **'No penalties, the norm is lower. Rest and come back strong.'**
  String get gamRecoveryHint;

  /// No description provided for @gamRestTitle.
  ///
  /// In en, this message translates to:
  /// **'Burnout protection'**
  String get gamRestTitle;

  /// No description provided for @gamRestHint.
  ///
  /// In en, this message translates to:
  /// **'Not in shape? Freeze today\'s penalties — no progress is lost.'**
  String get gamRestHint;

  /// No description provided for @gamRestButton.
  ///
  /// In en, this message translates to:
  /// **'Rest day / Sick'**
  String get gamRestButton;

  /// No description provided for @gamRestConfirm.
  ///
  /// In en, this message translates to:
  /// **'Freeze today\'s penalties? Your progress stays.'**
  String get gamRestConfirm;

  /// No description provided for @gamRestActive.
  ///
  /// In en, this message translates to:
  /// **'Today is a rest day, penalties are frozen'**
  String get gamRestActive;

  /// No description provided for @gamRestUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get gamRestUndo;

  /// No description provided for @gamAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get gamAchievements;

  /// No description provided for @gamUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked!'**
  String get gamUnlocked;

  /// No description provided for @gamHistory.
  ///
  /// In en, this message translates to:
  /// **'XP history'**
  String get gamHistory;

  /// No description provided for @gamNoEvents.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet — get things done to earn XP.'**
  String get gamNoEvents;

  /// No description provided for @achFirstTask.
  ///
  /// In en, this message translates to:
  /// **'First step'**
  String get achFirstTask;

  /// No description provided for @achFirstTaskDesc.
  ///
  /// In en, this message translates to:
  /// **'First completed task'**
  String get achFirstTaskDesc;

  /// No description provided for @achRhythm7.
  ///
  /// In en, this message translates to:
  /// **'Weekly rhythm'**
  String get achRhythm7;

  /// No description provided for @achRhythm7Desc.
  ///
  /// In en, this message translates to:
  /// **'7 days in a row with habits'**
  String get achRhythm7Desc;

  /// No description provided for @achLevel5.
  ///
  /// In en, this message translates to:
  /// **'Level 5'**
  String get achLevel5;

  /// No description provided for @achLevel5Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 5'**
  String get achLevel5Desc;

  /// No description provided for @achFirstGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal closed'**
  String get achFirstGoal;

  /// No description provided for @achFirstGoalDesc.
  ///
  /// In en, this message translates to:
  /// **'First completed goal'**
  String get achFirstGoalDesc;

  /// No description provided for @achComeback.
  ///
  /// In en, this message translates to:
  /// **'Comeback'**
  String get achComeback;

  /// No description provided for @achComebackDesc.
  ///
  /// In en, this message translates to:
  /// **'×2 XP after a 3+ day pause'**
  String get achComebackDesc;

  /// No description provided for @achFirstSeason.
  ///
  /// In en, this message translates to:
  /// **'First season'**
  String get achFirstSeason;

  /// No description provided for @achFirstSeasonDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish a 4-week cycle'**
  String get achFirstSeasonDesc;

  /// No description provided for @gamEventTask.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get gamEventTask;

  /// No description provided for @gamEventTaskUndo.
  ///
  /// In en, this message translates to:
  /// **'Task reopened'**
  String get gamEventTaskUndo;

  /// No description provided for @gamEventSubtask.
  ///
  /// In en, this message translates to:
  /// **'Subtask completed'**
  String get gamEventSubtask;

  /// No description provided for @gamEventSubtaskUndo.
  ///
  /// In en, this message translates to:
  /// **'Subtask reopened'**
  String get gamEventSubtaskUndo;

  /// No description provided for @gamEventHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit completed'**
  String get gamEventHabit;

  /// No description provided for @gamEventHabitUndo.
  ///
  /// In en, this message translates to:
  /// **'Habit unchecked'**
  String get gamEventHabitUndo;

  /// No description provided for @gamEventMilestone.
  ///
  /// In en, this message translates to:
  /// **'Milestone completed'**
  String get gamEventMilestone;

  /// No description provided for @gamEventMilestoneUndo.
  ///
  /// In en, this message translates to:
  /// **'Milestone reopened'**
  String get gamEventMilestoneUndo;

  /// No description provided for @gamEventGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal completed'**
  String get gamEventGoal;

  /// No description provided for @gamEventGoalUndo.
  ///
  /// In en, this message translates to:
  /// **'Goal reopened'**
  String get gamEventGoalUndo;

  /// No description provided for @gamEventPenalty.
  ///
  /// In en, this message translates to:
  /// **'Penalty for misses'**
  String get gamEventPenalty;

  /// No description provided for @gamEventShield.
  ///
  /// In en, this message translates to:
  /// **'Shield saved a penalty'**
  String get gamEventShield;

  /// No description provided for @gamEventRest.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get gamEventRest;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @activityLevel0.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get activityLevel0;

  /// No description provided for @activityLevel1.
  ///
  /// In en, this message translates to:
  /// **'Few'**
  String get activityLevel1;

  /// No description provided for @activityLevel2.
  ///
  /// In en, this message translates to:
  /// **'Some'**
  String get activityLevel2;

  /// No description provided for @activityLevel3.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get activityLevel3;

  /// No description provided for @activityLevel4.
  ///
  /// In en, this message translates to:
  /// **'Lots'**
  String get activityLevel4;

  /// No description provided for @homeHabitsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Habits done: {count}'**
  String homeHabitsCompleted(int count);

  /// No description provided for @homeNoHabitsThatDay.
  ///
  /// In en, this message translates to:
  /// **'No habits were recorded on this day'**
  String get homeNoHabitsThatDay;

  /// No description provided for @habitStatusNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get habitStatusNotScheduled;

  /// No description provided for @habitStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get habitStatusMissed;

  /// No description provided for @notesSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get notesSortLabel;

  /// No description provided for @notesSortUpdated.
  ///
  /// In en, this message translates to:
  /// **'By updated'**
  String get notesSortUpdated;

  /// No description provided for @notesSortCreated.
  ///
  /// In en, this message translates to:
  /// **'By created'**
  String get notesSortCreated;

  /// No description provided for @notesSortTitle.
  ///
  /// In en, this message translates to:
  /// **'By title'**
  String get notesSortTitle;

  /// No description provided for @notesTagAll.
  ///
  /// In en, this message translates to:
  /// **'All tags'**
  String get notesTagAll;

  /// No description provided for @notesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search text and #tags'**
  String get notesSearchHint;

  /// No description provided for @notesNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get notesNothingFound;

  /// No description provided for @tasksSubtasksProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} items'**
  String tasksSubtasksProgress(int done, int total);

  /// No description provided for @tasksSubtasksShow.
  ///
  /// In en, this message translates to:
  /// **'Show subtasks'**
  String get tasksSubtasksShow;

  /// No description provided for @tasksSubtasksHide.
  ///
  /// In en, this message translates to:
  /// **'Hide subtasks'**
  String get tasksSubtasksHide;

  /// No description provided for @tasksSubtasksSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done · {percent}%'**
  String tasksSubtasksSummary(int done, int total, int percent);

  /// No description provided for @taskPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get taskPin;

  /// No description provided for @taskUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get taskUnpin;

  /// No description provided for @settingsCustomization.
  ///
  /// In en, this message translates to:
  /// **'Customization'**
  String get settingsCustomization;

  /// No description provided for @settingsCustomizationHint.
  ///
  /// In en, this message translates to:
  /// **'Save your own palettes and pick a font'**
  String get settingsCustomizationHint;

  /// No description provided for @settingsCustomPalette.
  ///
  /// In en, this message translates to:
  /// **'Custom palette'**
  String get settingsCustomPalette;

  /// No description provided for @settingsUseCustomColors.
  ///
  /// In en, this message translates to:
  /// **'Use your own colors'**
  String get settingsUseCustomColors;

  /// No description provided for @settingsColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get settingsColors;

  /// No description provided for @colorPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get colorPrimary;

  /// No description provided for @colorSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get colorSecondary;

  /// No description provided for @colorTertiary.
  ///
  /// In en, this message translates to:
  /// **'Tertiary'**
  String get colorTertiary;

  /// No description provided for @colorBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get colorBackground;

  /// No description provided for @settingsResetPalette.
  ///
  /// In en, this message translates to:
  /// **'Reset to built-in'**
  String get settingsResetPalette;

  /// No description provided for @settingsMyPalettes.
  ///
  /// In en, this message translates to:
  /// **'My palettes'**
  String get settingsMyPalettes;

  /// No description provided for @settingsSavePalette.
  ///
  /// In en, this message translates to:
  /// **'Save palette'**
  String get settingsSavePalette;

  /// No description provided for @settingsPalettesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Saved color and font combinations will appear here'**
  String get settingsPalettesEmpty;

  /// No description provided for @settingsFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get settingsFont;

  /// No description provided for @settingsFontSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsFontSystem;

  /// No description provided for @settingsPaletteName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsPaletteName;

  /// No description provided for @settingsPaletteNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Night forest'**
  String get settingsPaletteNameHint;

  /// No description provided for @settingsPickColor.
  ///
  /// In en, this message translates to:
  /// **'Choose {label}'**
  String settingsPickColor(String label);

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders for tasks and events'**
  String get settingsRemindersTitle;

  /// No description provided for @settingsRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'10 minutes before events and in the morning for tasks'**
  String get settingsRemindersSubtitle;

  /// No description provided for @settingsWeeklyReport.
  ///
  /// In en, this message translates to:
  /// **'Weekly report'**
  String get settingsWeeklyReport;

  /// No description provided for @settingsWeeklyReportHint.
  ///
  /// In en, this message translates to:
  /// **'Sunday evening — how your week went'**
  String get settingsWeeklyReportHint;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly report'**
  String get reportTitle;

  /// No description provided for @reportBody.
  ///
  /// In en, this message translates to:
  /// **'Habits {percent}% · {done} tasks this week'**
  String reportBody(int percent, int done);

  /// No description provided for @settingsCheckReminders.
  ///
  /// In en, this message translates to:
  /// **'Check reminders'**
  String get settingsCheckReminders;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @emptyLabel.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get emptyLabel;

  /// No description provided for @calendarTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Task · {priority}'**
  String calendarTaskLabel(String priority);

  /// No description provided for @calendarEventLabel.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get calendarEventLabel;

  /// No description provided for @calendarEventsLabel.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get calendarEventsLabel;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @calendarNewEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get calendarNewEvent;

  /// No description provided for @calendarEditEvent.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get calendarEditEvent;

  /// No description provided for @calendarTimeOptional.
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get calendarTimeOptional;

  /// No description provided for @calendarDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get calendarDescriptionOptional;

  /// No description provided for @calendarImportance.
  ///
  /// In en, this message translates to:
  /// **'Importance'**
  String get calendarImportance;

  /// No description provided for @goalEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get goalEditTitle;

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @goalNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get goalNewTitle;

  /// No description provided for @goalTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get goalTitleLabel;

  /// No description provided for @goalTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get goalTitleRequired;

  /// No description provided for @goalDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description / motivation'**
  String get goalDescriptionLabel;

  /// No description provided for @goalTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target value'**
  String get goalTargetLabel;

  /// No description provided for @goalUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get goalUnitLabel;

  /// No description provided for @goalUnitRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a unit'**
  String get goalUnitRequired;

  /// No description provided for @goalPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan and breakdown'**
  String get goalPlanTitle;

  /// No description provided for @goalTemplate.
  ///
  /// In en, this message translates to:
  /// **'Goal template'**
  String get goalTemplate;

  /// No description provided for @goalDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get goalDue;

  /// No description provided for @goalClearDue.
  ///
  /// In en, this message translates to:
  /// **'Clear due date'**
  String get goalClearDue;

  /// No description provided for @goalIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get goalIcon;

  /// No description provided for @goalTplMetric.
  ///
  /// In en, this message translates to:
  /// **'Success metric'**
  String get goalTplMetric;

  /// No description provided for @goalTplMetricText.
  ///
  /// In en, this message translates to:
  /// **'How will I know the goal is reached?'**
  String get goalTplMetricText;

  /// No description provided for @goalTplSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps for the week'**
  String get goalTplSteps;

  /// No description provided for @goalTplStep.
  ///
  /// In en, this message translates to:
  /// **'Step {index}'**
  String goalTplStep(int index);

  /// No description provided for @goalTplResources.
  ///
  /// In en, this message translates to:
  /// **'Resources and obstacles'**
  String get goalTplResources;

  /// No description provided for @goalTplResourcesText.
  ///
  /// In en, this message translates to:
  /// **'What I have and what I need to find'**
  String get goalTplResourcesText;

  /// No description provided for @goalTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above zero'**
  String get goalTargetInvalid;

  /// No description provided for @goalPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get goalPickDate;

  /// No description provided for @goalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals yet. Add your first one.'**
  String get goalsEmpty;

  /// No description provided for @taskNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get taskNoDate;

  /// No description provided for @taskEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEditTitle;

  /// No description provided for @taskSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get taskSaveButton;

  /// No description provided for @taskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a task name'**
  String get taskTitleRequired;

  /// No description provided for @taskDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Description, links and details'**
  String get taskDetailsLabel;

  /// No description provided for @taskAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get taskAddTime;

  /// No description provided for @taskRemoveDate.
  ///
  /// In en, this message translates to:
  /// **'Remove date'**
  String get taskRemoveDate;

  /// No description provided for @taskImportance.
  ///
  /// In en, this message translates to:
  /// **'Importance'**
  String get taskImportance;

  /// No description provided for @taskRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get taskRepeatLabel;

  /// No description provided for @taskRepeatNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get taskRepeatNever;

  /// No description provided for @taskRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get taskRepeatDaily;

  /// No description provided for @taskRepeat2Days.
  ///
  /// In en, this message translates to:
  /// **'Every 2 days'**
  String get taskRepeat2Days;

  /// No description provided for @taskRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get taskRepeatWeekly;

  /// No description provided for @taskRepeat2Weeks.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get taskRepeat2Weeks;

  /// No description provided for @taskRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get taskRepeatMonthly;

  /// No description provided for @taskTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags, comma separated'**
  String get taskTagsLabel;

  /// No description provided for @taskTagsHint.
  ///
  /// In en, this message translates to:
  /// **'work, health, urgent'**
  String get taskTagsHint;

  /// No description provided for @taskPinLabel.
  ///
  /// In en, this message translates to:
  /// **'Pin task'**
  String get taskPinLabel;

  /// No description provided for @taskSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskSubtasks;

  /// No description provided for @taskAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get taskAddItem;

  /// No description provided for @taskItemHint.
  ///
  /// In en, this message translates to:
  /// **'Item {index}'**
  String taskItemHint(int index);

  /// No description provided for @taskRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get taskRemoveItem;

  /// No description provided for @iconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get iconLabel;

  /// No description provided for @noteCategoryNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteCategoryNote;

  /// No description provided for @iconSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get iconSchool;

  /// No description provided for @iconWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get iconWorkout;

  /// No description provided for @iconWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get iconWork;

  /// No description provided for @iconPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get iconPersonal;

  /// No description provided for @noteTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get noteTagsLabel;

  /// No description provided for @noteToolbarTodo.
  ///
  /// In en, this message translates to:
  /// **'Checkbox'**
  String get noteToolbarTodo;

  /// No description provided for @noteToolbarHeading.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get noteToolbarHeading;

  /// No description provided for @noteToolbarList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get noteToolbarList;

  /// No description provided for @noteToolbarTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get noteToolbarTag;

  /// No description provided for @noteToolbarLink.
  ///
  /// In en, this message translates to:
  /// **'Link to a goal or task'**
  String get noteToolbarLink;

  /// No description provided for @noteTagAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get noteTagAdd;

  /// No description provided for @noteTagAddHint.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get noteTagAddHint;

  /// No description provided for @noteLinkChoose.
  ///
  /// In en, this message translates to:
  /// **'Link the note'**
  String get noteLinkChoose;

  /// No description provided for @noteLinkGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get noteLinkGoal;

  /// No description provided for @noteLinkTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get noteLinkTask;

  /// No description provided for @noteLinkClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the link'**
  String get noteLinkClear;

  /// No description provided for @noteFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Start writing…'**
  String get noteFieldHint;

  /// No description provided for @noteTagsHint.
  ///
  /// In en, this message translates to:
  /// **'study, project, ideas'**
  String get noteTagsHint;

  /// No description provided for @noteLinkNotCreated.
  ///
  /// In en, this message translates to:
  /// **'Note «{title}» is not created yet'**
  String noteLinkNotCreated(String title);

  /// No description provided for @noteLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get noteLinks;

  /// No description provided for @noteBacklinks.
  ///
  /// In en, this message translates to:
  /// **'Backlinks'**
  String get noteBacklinks;

  /// No description provided for @habitWhyLabel.
  ///
  /// In en, this message translates to:
  /// **'Why this habit and how to do it'**
  String get habitWhyLabel;

  /// No description provided for @habitStructureTitle.
  ///
  /// In en, this message translates to:
  /// **'Structure and notes'**
  String get habitStructureTitle;

  /// No description provided for @habitItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit items'**
  String get habitItemsTitle;

  /// No description provided for @habitItemHint.
  ///
  /// In en, this message translates to:
  /// **'For example: warm-up {index}'**
  String habitItemHint(int index);

  /// No description provided for @blockText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get blockText;

  /// No description provided for @blockHeading1.
  ///
  /// In en, this message translates to:
  /// **'Heading 1'**
  String get blockHeading1;

  /// No description provided for @blockHeading2.
  ///
  /// In en, this message translates to:
  /// **'Heading 2'**
  String get blockHeading2;

  /// No description provided for @blockBullet.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get blockBullet;

  /// No description provided for @blockTodo.
  ///
  /// In en, this message translates to:
  /// **'Checkbox'**
  String get blockTodo;

  /// No description provided for @blockHint.
  ///
  /// In en, this message translates to:
  /// **'Write here. [[Links]] and #tags are supported'**
  String get blockHint;

  /// No description provided for @blockSettings.
  ///
  /// In en, this message translates to:
  /// **'Block settings'**
  String get blockSettings;

  /// No description provided for @blockMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get blockMoveUp;

  /// No description provided for @blockMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get blockMoveDown;

  /// No description provided for @blockDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete block'**
  String get blockDelete;

  /// No description provided for @notificationTaskToday.
  ///
  /// In en, this message translates to:
  /// **'Task for today'**
  String get notificationTaskToday;

  /// No description provided for @notificationEventSoon.
  ///
  /// In en, this message translates to:
  /// **'Event soon'**
  String get notificationEventSoon;

  /// No description provided for @notificationEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get notificationEvent;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Tasks and reminders'**
  String get notificationChannelName;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders about tasks and events'**
  String get notificationChannelDescription;

  /// No description provided for @historyTopHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top habits (30 days)'**
  String get historyTopHabitsTitle;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// No description provided for @historyWeekAgo.
  ///
  /// In en, this message translates to:
  /// **'A week ago'**
  String get historyWeekAgo;

  /// No description provided for @historyPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get historyPickDate;

  /// No description provided for @historyHabitsLine.
  ///
  /// In en, this message translates to:
  /// **'Habits: {done} of {due}'**
  String historyHabitsLine(int done, int due);

  /// No description provided for @historyTasksLine.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed: {count}'**
  String historyTasksLine(int count);

  /// No description provided for @historyNotesLine.
  ///
  /// In en, this message translates to:
  /// **'Notes edited: {count}'**
  String historyNotesLine(int count);

  /// No description provided for @historyGoalsLine.
  ///
  /// In en, this message translates to:
  /// **'Goals updated: {count}'**
  String historyGoalsLine(int count);

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was recorded on this day'**
  String get historyEmpty;

  /// No description provided for @historyComparePrevious.
  ///
  /// In en, this message translates to:
  /// **'Compared to the previous day'**
  String get historyComparePrevious;

  /// No description provided for @historyCompareWeek.
  ///
  /// In en, this message translates to:
  /// **'Compared to a week ago'**
  String get historyCompareWeek;

  /// No description provided for @historyDiffHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get historyDiffHabits;

  /// No description provided for @historyDiffTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get historyDiffTasks;

  /// No description provided for @historyDiffNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get historyDiffNotes;

  /// No description provided for @historyDiffGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get historyDiffGoals;

  /// No description provided for @historyDoneTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks'**
  String get historyDoneTasksTitle;

  /// No description provided for @historyDoneHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Completed habits'**
  String get historyDoneHabitsTitle;

  /// No description provided for @goalCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get goalCategoryLabel;

  /// No description provided for @goalCategoryYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get goalCategoryYear;

  /// No description provided for @goalCategoryMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get goalCategoryMonth;

  /// No description provided for @goalCategoryDream.
  ///
  /// In en, this message translates to:
  /// **'Dream'**
  String get goalCategoryDream;

  /// No description provided for @noteFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get noteFolderLabel;

  /// No description provided for @noteFolderIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas'**
  String get noteFolderIdeas;

  /// No description provided for @noteFolderJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get noteFolderJournal;

  /// No description provided for @noteFolderKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get noteFolderKnowledge;

  /// No description provided for @tasksShowDone.
  ///
  /// In en, this message translates to:
  /// **'Show completed ({count})'**
  String tasksShowDone(int count);

  /// No description provided for @tasksHideDone.
  ///
  /// In en, this message translates to:
  /// **'Hide completed'**
  String get tasksHideDone;

  /// No description provided for @historyLastDays.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get historyLastDays;

  /// No description provided for @historyDayRow.
  ///
  /// In en, this message translates to:
  /// **'Habits {done}/{due} · Tasks {tasks} · Notes {notes} · Goals {goals}'**
  String historyDayRow(int done, int due, int tasks, int notes, int goals);

  /// No description provided for @notificationHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for a habit'**
  String get notificationHabitTitle;

  /// No description provided for @remindMorningTime.
  ///
  /// In en, this message translates to:
  /// **'Morning reminder for tasks'**
  String get remindMorningTime;

  /// No description provided for @remindWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Reminder days'**
  String get remindWeekdays;

  /// No description provided for @remindEventOffset.
  ///
  /// In en, this message translates to:
  /// **'Remind about events'**
  String get remindEventOffset;

  /// No description provided for @remindAtTime.
  ///
  /// In en, this message translates to:
  /// **'At start time'**
  String get remindAtTime;

  /// No description provided for @remindMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min before'**
  String remindMinutes(int count);

  /// No description provided for @remindHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get remindHour;

  /// No description provided for @remindDay.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get remindDay;

  /// No description provided for @remindDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get remindDefaultLabel;

  /// No description provided for @remindOff.
  ///
  /// In en, this message translates to:
  /// **'Don\'t remind'**
  String get remindOff;

  /// No description provided for @remindLabel.
  ///
  /// In en, this message translates to:
  /// **'Remind'**
  String get remindLabel;

  /// No description provided for @habitReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get habitReminderLabel;

  /// No description provided for @habitReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get habitReminderOff;

  /// No description provided for @syncFull.
  ///
  /// In en, this message translates to:
  /// **'Full resync'**
  String get syncFull;

  /// No description provided for @syncFullHint.
  ///
  /// In en, this message translates to:
  /// **'Download all server data again and upload local changes'**
  String get syncFullHint;

  /// No description provided for @settingsWidgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Home screen widget'**
  String get settingsWidgetTitle;

  /// No description provided for @settingsWidgetHint.
  ///
  /// In en, this message translates to:
  /// **'Add the Life Tracker widget to your home screen: long-press the desktop → Widgets. It shows upcoming tasks and habit progress.'**
  String get settingsWidgetHint;

  /// No description provided for @settingsWidgetRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh widget'**
  String get settingsWidgetRefresh;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @goalsFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals in this folder yet'**
  String get goalsFolderEmpty;

  /// No description provided for @notesFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes in this folder yet'**
  String get notesFolderEmpty;

  /// No description provided for @actionDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get actionDecrease;

  /// No description provided for @actionIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get actionIncrease;

  /// No description provided for @habitFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get habitFolderLabel;

  /// No description provided for @habitFolderHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get habitFolderHealth;

  /// No description provided for @habitFolderWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get habitFolderWork;

  /// No description provided for @habitFolderStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get habitFolderStudy;

  /// No description provided for @habitFolderHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get habitFolderHome;

  /// No description provided for @habitFolderPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get habitFolderPersonal;

  /// No description provided for @habitsFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits in this folder yet'**
  String get habitsFolderEmpty;

  /// No description provided for @historyChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get historyChartTitle;

  /// No description provided for @historyNoPlan.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day'**
  String get historyNoPlan;

  /// No description provided for @historyVsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Compared to yesterday'**
  String get historyVsYesterday;

  /// No description provided for @historyVsWeekAgo.
  ///
  /// In en, this message translates to:
  /// **'Compared to a week ago'**
  String get historyVsWeekAgo;

  /// No description provided for @historyDaySentence.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done ({percent}%)'**
  String historyDaySentence(int done, int total, int percent);

  /// No description provided for @calendarTimeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Time must be in HH:MM format'**
  String get calendarTimeInvalid;

  /// No description provided for @checkinValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value for the day'**
  String get checkinValueLabel;

  /// No description provided for @checkinHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell to mark the day done. Long-press to set the value or freeze the day.'**
  String get checkinHint;

  /// No description provided for @settingsDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsDataTitle;

  /// No description provided for @settingsDataHint.
  ///
  /// In en, this message translates to:
  /// **'Export a full copy of habits, tasks, notes, goals and events to a JSON file. Import merges a backup without overwriting newer local edits.'**
  String get settingsDataHint;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get backupExport;

  /// No description provided for @backupImport.
  ///
  /// In en, this message translates to:
  /// **'Import from backup'**
  String get backupImport;

  /// No description provided for @backupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupExported;

  /// No description provided for @backupExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the backup file'**
  String get backupExportFailed;

  /// No description provided for @backupInvalidFile.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Life Tracker backup'**
  String get backupInvalidFile;

  /// No description provided for @backupImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get backupImportFailed;

  /// No description provided for @backupImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import backup?'**
  String get backupImportTitle;

  /// No description provided for @backupImportHint.
  ///
  /// In en, this message translates to:
  /// **'Records from the file will be merged with the existing ones. Newer local edits win.'**
  String get backupImportHint;

  /// No description provided for @backupImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} records'**
  String backupImported(int count);

  /// No description provided for @backupExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV summary'**
  String get backupExportCsv;

  /// No description provided for @checkinSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Day check-in'**
  String get checkinSheetTitle;

  /// No description provided for @checkinMood.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get checkinMood;

  /// No description provided for @checkinEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get checkinEnergy;

  /// No description provided for @checkinSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep, hours'**
  String get checkinSleep;

  /// No description provided for @checkinNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note for the day'**
  String get checkinNoteLabel;

  /// No description provided for @checkinNoteHint.
  ///
  /// In en, this message translates to:
  /// **'A couple of words about how the day went'**
  String get checkinNoteHint;

  /// No description provided for @checkinHabitsSection.
  ///
  /// In en, this message translates to:
  /// **'Habits of the day'**
  String get checkinHabitsSection;

  /// No description provided for @settingsDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get settingsDayTitle;

  /// No description provided for @settingsDayEndTitle.
  ///
  /// In en, this message translates to:
  /// **'Day ends at'**
  String get settingsDayEndTitle;

  /// No description provided for @settingsDayEndHint.
  ///
  /// In en, this message translates to:
  /// **'Entries made at night before this time count towards the previous logical day.'**
  String get settingsDayEndHint;

  /// No description provided for @habitsFreezeLimit.
  ///
  /// In en, this message translates to:
  /// **'Freezes per week'**
  String get habitsFreezeLimit;

  /// No description provided for @habitsFreezeLimitHint.
  ///
  /// In en, this message translates to:
  /// **'A frozen day does not break a streak. Freeze any day of the current week: long-press it in the habit calendar.'**
  String get habitsFreezeLimitHint;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get reviewTitle;

  /// No description provided for @reviewSentence.
  ///
  /// In en, this message translates to:
  /// **'Habits {done}/{due}, tasks {tasks} done'**
  String reviewSentence(int done, int due, int tasks);

  /// No description provided for @reviewBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day'**
  String get reviewBestDay;

  /// No description provided for @reviewNoData.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned this week yet'**
  String get reviewNoData;

  /// No description provided for @reviewNoPrev.
  ///
  /// In en, this message translates to:
  /// **'no data'**
  String get reviewNoPrev;

  /// No description provided for @heatmapYearTitle.
  ///
  /// In en, this message translates to:
  /// **'Year of days'**
  String get heatmapYearTitle;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// No description provided for @insightsNotEnough.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet: check-ins for {count} of {min} days'**
  String insightsNotEnough(int count, int min);

  /// No description provided for @insightsNone.
  ///
  /// In en, this message translates to:
  /// **'No clear patterns in your data yet.'**
  String get insightsNone;

  /// No description provided for @insightSleepMoodUp.
  ///
  /// In en, this message translates to:
  /// **'On longer-sleep days your mood is higher by {diff}'**
  String insightSleepMoodUp(String diff);

  /// No description provided for @insightSleepMoodDown.
  ///
  /// In en, this message translates to:
  /// **'On longer-sleep days your mood is lower by {diff}'**
  String insightSleepMoodDown(String diff);

  /// No description provided for @insightSleepEnergyUp.
  ///
  /// In en, this message translates to:
  /// **'On longer-sleep days your energy is higher by {diff}'**
  String insightSleepEnergyUp(String diff);

  /// No description provided for @insightSleepEnergyDown.
  ///
  /// In en, this message translates to:
  /// **'On longer-sleep days your energy is lower by {diff}'**
  String insightSleepEnergyDown(String diff);

  /// No description provided for @insightHabitsMoodUp.
  ///
  /// In en, this message translates to:
  /// **'On days with all habits done your mood is higher by {diff}'**
  String insightHabitsMoodUp(String diff);

  /// No description provided for @insightHabitsMoodDown.
  ///
  /// In en, this message translates to:
  /// **'On days with all habits done your mood is lower by {diff}'**
  String insightHabitsMoodDown(String diff);

  /// No description provided for @insightHabitsEnergyUp.
  ///
  /// In en, this message translates to:
  /// **'On days with all habits done your energy is higher by {diff}'**
  String insightHabitsEnergyUp(String diff);

  /// No description provided for @insightHabitsEnergyDown.
  ///
  /// In en, this message translates to:
  /// **'On days with all habits done your energy is lower by {diff}'**
  String insightHabitsEnergyDown(String diff);

  /// No description provided for @paletteTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get paletteTitle;

  /// No description provided for @paletteSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Start typing a command...'**
  String get paletteSearchHint;

  /// No description provided for @paletteEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get paletteEmpty;

  /// No description provided for @paletteGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to'**
  String get paletteGoTo;

  /// No description provided for @paletteShortcutHint.
  ///
  /// In en, this message translates to:
  /// **'Ctrl+K'**
  String get paletteShortcutHint;

  /// No description provided for @settingsSectionDay.
  ///
  /// In en, this message translates to:
  /// **'Day and progress'**
  String get settingsSectionDay;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionSync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get settingsSectionSync;

  /// No description provided for @settingsSectionData.
  ///
  /// In en, this message translates to:
  /// **'Data and backup'**
  String get settingsSectionData;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @settingsIncludeHabits.
  ///
  /// In en, this message translates to:
  /// **'Count habits in day progress'**
  String get settingsIncludeHabits;

  /// No description provided for @settingsIncludeHabitsHint.
  ///
  /// In en, this message translates to:
  /// **'Completed habits add to the day percentage along with tasks'**
  String get settingsIncludeHabitsHint;

  /// No description provided for @settingsFocusLimit.
  ///
  /// In en, this message translates to:
  /// **'Day focus limit'**
  String get settingsFocusLimit;

  /// No description provided for @settingsFocusLimitHint.
  ///
  /// In en, this message translates to:
  /// **'How many tasks the Today list shows'**
  String get settingsFocusLimitHint;

  /// No description provided for @settingsPermUnknown.
  ///
  /// In en, this message translates to:
  /// **'Notification permission: unknown'**
  String get settingsPermUnknown;

  /// No description provided for @settingsPermGranted.
  ///
  /// In en, this message translates to:
  /// **'Notification permission granted'**
  String get settingsPermGranted;

  /// No description provided for @settingsPermDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked by Android'**
  String get settingsPermDenied;

  /// No description provided for @settingsPermHint.
  ///
  /// In en, this message translates to:
  /// **'Enable them for Life Tracker in system settings'**
  String get settingsPermHint;

  /// No description provided for @settingsPermRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get settingsPermRequest;

  /// No description provided for @settingsPermOpen.
  ///
  /// In en, this message translates to:
  /// **'System settings'**
  String get settingsPermOpen;

  /// No description provided for @checkinMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning check-in reminder'**
  String get checkinMorning;

  /// No description provided for @checkinEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening check-in reminder'**
  String get checkinEvening;

  /// No description provided for @settingsTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get settingsTimeTitle;

  /// No description provided for @settingsQuietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours (Do not disturb)'**
  String get settingsQuietHours;

  /// No description provided for @settingsQuietFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get settingsQuietFrom;

  /// No description provided for @settingsQuietTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get settingsQuietTo;

  /// No description provided for @settingsTestNotification.
  ///
  /// In en, this message translates to:
  /// **'Test notification'**
  String get settingsTestNotification;

  /// No description provided for @settingsCompactCards.
  ///
  /// In en, this message translates to:
  /// **'Compact cards'**
  String get settingsCompactCards;

  /// No description provided for @settingsGitHub.
  ///
  /// In en, this message translates to:
  /// **'GitHub repository'**
  String get settingsGitHub;

  /// No description provided for @checkinMorningTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning check-in'**
  String get checkinMorningTitle;

  /// No description provided for @checkinMorningBody.
  ///
  /// In en, this message translates to:
  /// **'Take 15 seconds: mood, energy, sleep'**
  String get checkinMorningBody;

  /// No description provided for @checkinEveningTitle.
  ///
  /// In en, this message translates to:
  /// **'Evening check-in'**
  String get checkinEveningTitle;

  /// No description provided for @checkinEveningBody.
  ///
  /// In en, this message translates to:
  /// **'Fill in today\'s check-in before the day is over'**
  String get checkinEveningBody;

  /// No description provided for @testNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Test notification'**
  String get testNotificationTitle;

  /// No description provided for @testNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Reminders work! This is what they look like.'**
  String get testNotificationBody;

  /// No description provided for @remindCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get remindCustom;

  /// No description provided for @remindCustomMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes before'**
  String get remindCustomMinutesLabel;

  /// No description provided for @remindMinutesSuffix.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get remindMinutesSuffix;

  /// No description provided for @remindAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder'**
  String get remindAdd;

  /// No description provided for @remindEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get remindEmpty;

  /// No description provided for @remindExactTime.
  ///
  /// In en, this message translates to:
  /// **'At an exact time'**
  String get remindExactTime;

  /// No description provided for @remindDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove this reminder'**
  String get remindDelete;

  /// No description provided for @reminderRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat reminder'**
  String get reminderRepeatLabel;

  /// No description provided for @reminderRepeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get reminderRepeatOnce;

  /// No description provided for @reminderRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get reminderRepeatDaily;

  /// No description provided for @reminderRepeatWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get reminderRepeatWeekdays;

  /// No description provided for @reminderRepeatWeekends.
  ///
  /// In en, this message translates to:
  /// **'Weekends'**
  String get reminderRepeatWeekends;

  /// No description provided for @reminderRepeatDays.
  ///
  /// In en, this message translates to:
  /// **'Days of week'**
  String get reminderRepeatDays;

  /// No description provided for @reminderRepeatInterval.
  ///
  /// In en, this message translates to:
  /// **'Custom interval'**
  String get reminderRepeatInterval;

  /// No description provided for @reminderIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat every (minutes)'**
  String get reminderIntervalLabel;

  /// No description provided for @taskGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get taskGoalLabel;

  /// No description provided for @taskGoalNone.
  ///
  /// In en, this message translates to:
  /// **'No goal'**
  String get taskGoalNone;

  /// No description provided for @tasksCarryOver.
  ///
  /// In en, this message translates to:
  /// **'Move unfinished to today'**
  String get tasksCarryOver;

  /// No description provided for @tasksCarryOverEmpty.
  ///
  /// In en, this message translates to:
  /// **'No overdue tasks'**
  String get tasksCarryOverEmpty;

  /// No description provided for @tasksCarriedOver.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} tasks to today'**
  String tasksCarriedOver(int count);

  /// No description provided for @tasksSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get tasksSearchHint;

  /// No description provided for @goalsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search goals'**
  String get goalsSearchHint;

  /// No description provided for @habitDifficultyMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get habitDifficultyMin;

  /// No description provided for @habitDifficultyNorm.
  ///
  /// In en, this message translates to:
  /// **'Norm'**
  String get habitDifficultyNorm;

  /// No description provided for @habitDifficultyMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get habitDifficultyMax;

  /// No description provided for @habitDifficultyLabel.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get habitDifficultyLabel;

  /// No description provided for @habitDifficultyHint.
  ///
  /// In en, this message translates to:
  /// **'Min — easier day, Norm — regular target, Max — stretch day'**
  String get habitDifficultyHint;

  /// No description provided for @habitMinTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get habitMinTargetLabel;

  /// No description provided for @habitMaxTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get habitMaxTargetLabel;

  /// No description provided for @habitDifficultyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Keep the order: Min ≤ Norm ≤ Max'**
  String get habitDifficultyInvalid;

  /// No description provided for @homeMainFocus.
  ///
  /// In en, this message translates to:
  /// **'Main focus'**
  String get homeMainFocus;

  /// No description provided for @homeSearchCommandsHint.
  ///
  /// In en, this message translates to:
  /// **'Search, commands (Ctrl+K)...'**
  String get homeSearchCommandsHint;

  /// No description provided for @homeSeasonWeek.
  ///
  /// In en, this message translates to:
  /// **'Season {season} • Week {week}'**
  String homeSeasonWeek(int season, int week);

  /// No description provided for @homeRecoveryWeek.
  ///
  /// In en, this message translates to:
  /// **'Recovery week'**
  String get homeRecoveryWeek;

  /// No description provided for @remindEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable reminder'**
  String get remindEnable;

  /// No description provided for @remindDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable reminder'**
  String get remindDisable;

  /// No description provided for @goalArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get goalArchive;

  /// No description provided for @goalLinkedTasks.
  ///
  /// In en, this message translates to:
  /// **'Linked tasks: {count}'**
  String goalLinkedTasks(int count);

  /// No description provided for @goalMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get goalMilestones;

  /// No description provided for @goalMilestonesProgress.
  ///
  /// In en, this message translates to:
  /// **'Milestones: {done} of {total}'**
  String goalMilestonesProgress(int done, int total);

  /// No description provided for @goalMilestonesMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String goalMilestonesMore(int count);

  /// No description provided for @goalMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark the goal as done'**
  String get goalMarkDone;

  /// No description provided for @goalMarkNotDone.
  ///
  /// In en, this message translates to:
  /// **'Reopen the goal'**
  String get goalMarkNotDone;

  /// No description provided for @goalMilestoneOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get goalMilestoneOverdue;

  /// No description provided for @goalMilestoneDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get goalMilestoneDueToday;

  /// No description provided for @goalMilestonePending.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get goalMilestonePending;

  /// No description provided for @goalMilestoneDate.
  ///
  /// In en, this message translates to:
  /// **'Milestone date'**
  String get goalMilestoneDate;

  /// No description provided for @goalMilestoneClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear the date'**
  String get goalMilestoneClearDate;

  /// No description provided for @goalNoMilestones.
  ///
  /// In en, this message translates to:
  /// **'No milestones yet — add steps to the goal plan.'**
  String get goalNoMilestones;

  /// No description provided for @goalDeletedOpen.
  ///
  /// In en, this message translates to:
  /// **'The goal was deleted'**
  String get goalDeletedOpen;

  /// No description provided for @noteToTask.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get noteToTask;

  /// No description provided for @noteTaskCreated.
  ///
  /// In en, this message translates to:
  /// **'Task created from note'**
  String get noteTaskCreated;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
