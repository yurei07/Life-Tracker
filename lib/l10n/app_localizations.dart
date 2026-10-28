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

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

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

  /// No description provided for @settingsNextStage.
  ///
  /// In en, this message translates to:
  /// **'Export, import and reminders come in the next stage.'**
  String get settingsNextStage;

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
