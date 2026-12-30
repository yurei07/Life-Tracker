// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Life Tracker';

  @override
  String get navToday => 'Сегодня';

  @override
  String get navHabits => 'Привычки';

  @override
  String get navTasks => 'Задачи';

  @override
  String get navGoals => 'Цели';

  @override
  String get navSettings => 'Настройки';

  @override
  String get navCalendar => 'Календарь';

  @override
  String get save => 'Сохранить';

  @override
  String get unsavedTitle => 'Изменения не сохранены';

  @override
  String get unsavedBody => 'Выйти без сохранения? Введённое пропадёт.';

  @override
  String get unsavedLeave => 'Выйти';

  @override
  String get cancel => 'Отмена';

  @override
  String get undo => 'Отменить';

  @override
  String get taskDeleted => 'Задача удалена';

  @override
  String get noteDeleted => 'Заметка удалена';

  @override
  String get habitDeleted => 'Привычка удалена';

  @override
  String get goalDeleted => 'Цель удалена';

  @override
  String get eventDeleted => 'Событие удалено';

  @override
  String get saved => 'Сохранено';

  @override
  String get delete => 'Удалить';

  @override
  String get edit => 'Изменить';

  @override
  String get comingSoon => 'Скоро';

  @override
  String get todayEmpty => 'На сегодня привычек нет.';

  @override
  String get todayAddHabit => 'Добавить привычку';

  @override
  String todayProgress(int done, int total) {
    return 'Выполнено $done из $total';
  }

  @override
  String get todayAllDone => 'На сегодня всё выполнено. Отлично!';

  @override
  String get habitsTitle => 'Привычки';

  @override
  String get habitsEmpty => 'Привычек пока нет. Создай первую.';

  @override
  String get newHabit => 'Новая привычка';

  @override
  String get habitNewTitle => 'Новая привычка';

  @override
  String get habitEditTitle => 'Редактирование';

  @override
  String get habitNameLabel => 'Название';

  @override
  String get habitNameRequired => 'Введи название';

  @override
  String get habitTypeLabel => 'Тип';

  @override
  String get habitTypeCheck => 'Да / Нет';

  @override
  String get habitTypeCount => 'Число';

  @override
  String get habitTargetLabel => 'Цель на день';

  @override
  String get habitTargetInvalid => 'Введи число больше нуля';

  @override
  String get habitUnitLabel => 'Единица (необязательно)';

  @override
  String get habitUnitHint => 'страниц, стаканов, км';

  @override
  String get habitScheduleLabel => 'Расписание';

  @override
  String get scheduleDaily => 'Каждый день';

  @override
  String get scheduleWeekdays => 'По дням';

  @override
  String get scheduleWeekly => 'Несколько раз в неделю';

  @override
  String get habitSlotsTitle => 'Под-расписание по дням';

  @override
  String get habitSlotsHint =>
      'Например: понедельник 15:00 — грамматика, вторник 18:00 — слова.';

  @override
  String get habitSlotTopicHint => 'Что делать';

  @override
  String get habitWeekdaysRequired => 'Выбери хотя бы один день';

  @override
  String habitTimesPerWeekLabel(int count) {
    return 'Раз в неделю: $count';
  }

  @override
  String get habitColorLabel => 'Цвет';

  @override
  String get weekdayMon => 'Пн';

  @override
  String get weekdayTue => 'Вт';

  @override
  String get weekdayWed => 'Ср';

  @override
  String get weekdayThu => 'Чт';

  @override
  String get weekdayFri => 'Пт';

  @override
  String get weekdaySat => 'Сб';

  @override
  String get weekdaySun => 'Вс';

  @override
  String scheduleSummaryWeekly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count раза в неделю',
      many: '$count раз в неделю',
      few: '$count раза в неделю',
      one: '$count раз в неделю',
    );
    return '$_temp0';
  }

  @override
  String get statStreak => 'Серия';

  @override
  String get statBest => 'Лучшая';

  @override
  String get statRate => 'За 30 дней';

  @override
  String get statThisWeek => 'На этой неделе';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String streakWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count недели',
      many: '$count недель',
      few: '$count недели',
      one: '$count неделя',
    );
    return '$_temp0';
  }

  @override
  String weekProgress(int done, int total) {
    return '$done из $total за неделю';
  }

  @override
  String get actionMarkDone => 'Отметить выполненной';

  @override
  String get actionUndo => 'Снять отметку';

  @override
  String get actionFreeze => 'Заморозить сегодня';

  @override
  String get actionUnfreeze => 'Снять заморозку';

  @override
  String get freezeHint => 'Одна заморозка в неделю не даёт серии прерваться.';

  @override
  String get freezeUsed => 'Заморозка на этой неделе уже использована.';

  @override
  String get calendarTitle => 'Последние 12 недель';

  @override
  String get legendDone => 'Выполнено';

  @override
  String get legendFrozen => 'Заморожено';

  @override
  String get legendMissed => 'Пропущено';

  @override
  String get deleteHabitTitle => 'Удалить привычку?';

  @override
  String get deleteHabitBody => 'История выполнения тоже будет скрыта.';

  @override
  String get tasksComingSoon => 'Задачи появятся в следующем этапе.';

  @override
  String get goalsComingSoon => 'Цели появятся в следующем этапе.';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsTheme => 'Тема';

  @override
  String get settingsPalette => 'Палитра';

  @override
  String get settingsPaletteHint =>
      'Такие же цвета, как в Noctalia. Тёмный и светлый вариант переключаются вместе с темой.';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get settingsLanguage => 'Язык';

  @override
  String get settingsVersion => 'Версия';

  @override
  String get settingsSync => 'Синхронизация';

  @override
  String get syncServerLabel => 'Адрес сервера';

  @override
  String get syncTokenLabel => 'Токен';

  @override
  String get syncIntervalLabel => 'Автоматически каждые';

  @override
  String get syncManual => 'Вручную';

  @override
  String get syncMin5 => '5 мин';

  @override
  String get syncMin15 => '15 мин';

  @override
  String get syncHour1 => '1 час';

  @override
  String get syncOnStart =>
      'Синхронизировать при запуске и возврате в приложение';

  @override
  String get syncNow => 'Синхронизировать';

  @override
  String get syncIdle => 'Ещё не синхронизировано';

  @override
  String get syncRunning => 'Синхронизация...';

  @override
  String syncOk(String time, int sent, int received) {
    return 'Последняя синхронизация $time: отправлено $sent, получено $received';
  }

  @override
  String get syncSaved => 'Настройки сохранены';

  @override
  String get syncErrorNotConfigured => 'Укажи адрес сервера и токен.';

  @override
  String get syncErrorBadUrl =>
      'Адрес должен начинаться с http:// или https://';

  @override
  String get syncErrorNetwork =>
      'Нет связи с сервером. Проверь Tailscale и адрес.';

  @override
  String get syncErrorUnauthorized => 'Неверный токен.';

  @override
  String get syncErrorServer => 'Сервер ответил с ошибкой.';

  @override
  String get syncErrorUnknown => 'Что-то пошло не так.';

  @override
  String get syncStaleTitle => 'Давно не синхронизировалось';

  @override
  String syncStaleSubtitle(String when) {
    return 'Последний успешный синк: $when';
  }

  @override
  String get syncNeverSynced => 'ещё ни разу';

  @override
  String get syncRetry => 'Синхронизировать';

  @override
  String get syncJustNow => 'только что';

  @override
  String syncAgoHours(int n) {
    return '$n ч';
  }

  @override
  String syncAgoDays(int n) {
    return '$n дн';
  }

  @override
  String get navNotes => 'Заметки';

  @override
  String get greetingMorning => 'Доброе утро';

  @override
  String get greetingDay => 'Добрый день';

  @override
  String get greetingEvening => 'Добрый вечер';

  @override
  String get greetingNight => 'Доброй ночи';

  @override
  String get homeSubtitle => 'Вот как проходит твой день';

  @override
  String get homeHabits => 'Привычки на сегодня';

  @override
  String get homeTasks => 'Дела на сегодня';

  @override
  String get homeNotes => 'Последние заметки';

  @override
  String get homeHabitsEmpty => 'На сегодня привычек нет';

  @override
  String get homeTasksEmpty => 'Дел на сегодня нет';

  @override
  String get homeNotesEmpty => 'Заметок пока нет';

  @override
  String get homeViewAll => 'Все';

  @override
  String homePercent(int value) {
    return '$value%';
  }

  @override
  String homeHabitsSummary(int done, int total) {
    return 'Привычки · $done/$total';
  }

  @override
  String homeTasksSummary(int done, int total) {
    return 'Дела · $done/$total';
  }

  @override
  String get homeAllDone => 'Всё на сегодня закрыто. Отдыхай!';

  @override
  String get homeNothingToday => 'На сегодня ничего не запланировано';

  @override
  String get homeQuickAdd => 'Что нужно сделать?';

  @override
  String get tasksTitle => 'Задачи';

  @override
  String get tasksEmpty => 'Задач пока нет. Добавь первую.';

  @override
  String get tasksFilterAll => 'Все';

  @override
  String get tasksFilterToday => 'На сегодня';

  @override
  String get tasksAdd => 'Новая задача';

  @override
  String get tasksQuickHint => 'Добавить задачу';

  @override
  String get tasksDueToday => 'Сегодня';

  @override
  String get tasksDueTomorrow => 'Завтра';

  @override
  String get tasksNoDue => 'Без срока';

  @override
  String get tasksOverdue => 'Просрочено';

  @override
  String get tasksSectionDone => 'Выполненные';

  @override
  String get taskTitleLabel => 'Название';

  @override
  String get taskTitleHint => 'Например, позвонить в клинику';

  @override
  String get taskDueLabel => 'Срок';

  @override
  String get taskDeleteTitle => 'Удалить задачу?';

  @override
  String get taskDeleteBody => 'Задача исчезнет со всех устройств.';

  @override
  String get notesTitle => 'Заметки';

  @override
  String get notesEmpty => 'Заметок пока нет. Запиши мысль или добавь фото.';

  @override
  String get noteNewTitle => 'Новая заметка';

  @override
  String get noteEditTitle => 'Заметка';

  @override
  String get noteTitleLabel => 'Заголовок';

  @override
  String get noteTitleHint => 'О чём это?';

  @override
  String get noteBodyLabel => 'Текст';

  @override
  String get noteBodyHint => 'Запиши мысль...';

  @override
  String get noteAddPhoto => 'Добавить фото';

  @override
  String get noteChangePhoto => 'Заменить фото';

  @override
  String get noteRemovePhoto => 'Убрать фото';

  @override
  String get notePhotoUnavailable => 'Фото недоступно';

  @override
  String notePhotoUploadFailed(String error) {
    return 'Не удалось загрузить фото: $error';
  }

  @override
  String get noteSaveWithoutPhoto => 'Сохранить без фото';

  @override
  String get noteDeleteTitle => 'Удалить заметку?';

  @override
  String get noteDeleteBody => 'Заметка и фото исчезнут со всех устройств.';

  @override
  String get noteEmptyError => 'Добавь заголовок или текст';

  @override
  String get noteSaved => 'Заметка сохранена';

  @override
  String get noteWithoutTitle => 'Без заголовка';

  @override
  String get notePhotoNeedsSync =>
      'Чтобы фото сохранилось на сервере, заполни адрес и токен в настройках синхронизации.';

  @override
  String get homeFocusHint => 'Сфокусируйся на главном';

  @override
  String homeCreateTask(String query) {
    return 'Создать задачу «$query»';
  }

  @override
  String get homeSearchHint => 'Поиск по задачам, заметкам...';

  @override
  String get homeMyGoals => 'Мои цели';

  @override
  String get homeGoalDefault => 'Двигайся вперёд';

  @override
  String get homeActivityTitle => 'Активность за 12 недель';

  @override
  String get homeActivityHintTitle => 'Что показывает эта карта';

  @override
  String get homeActivityHintHabits =>
      'Привычки: доля выполненного плана дня. Учитываются только привычки, запланированные на этот день, — ежедневные и по дням недели. Выполненная привычка считается целиком, счётная — пропорционально (5 из 10 — это половина), замороженный день — как выполненный. Привычки «N раз в неделю» не обязательны в конкретный день, но если вы её выполнили — она засчитывается в этот день.';

  @override
  String get homeActivityHintTasks =>
      'Задачи: сколько вы выполнили в этот день — 1 даёт «Мало», 2 — «Есть», 3 — «Нормально», 4 и больше — «Много».';

  @override
  String get homeActivityHintColor =>
      'Клетка берёт то, что выше. До 25% — «Мало», до 50% — «Есть», до 75% — «Нормально», больше 75% — «Много».';

  @override
  String get homeActivityHintRest =>
      'Заметки, цели, события и чек-ины на цвет не влияют. Дни до добавления привычки остаются пустыми. Если задано время «День заканчивается в», ночные записи относятся к предыдущему дню.';

  @override
  String get homeWidgetDayProgress => 'Прогресс дня';

  @override
  String get homeWidgetStats => 'Быстрая статистика';

  @override
  String get homeWidgetGraph => 'Граф связей';

  @override
  String get homeWidgetGraphHint =>
      'Компактная карта ваших связей. Разверните на весь экран, чтобы рассмотреть её целиком.';

  @override
  String get graphEmpty =>
      'Связей пока нет: привяжите задачи к целям, заметки — к целям и задачам, используйте общие теги или упоминания [[...]].';

  @override
  String get graphHintTitle => 'Что показывает граф';

  @override
  String get graphHint1 =>
      'Узлы — цели, задачи, привычки, заметки и теги. Чем больше связей, тем крупнее узел; главные хабы и активные цели подсвечены красным.';

  @override
  String get graphHint2 =>
      'Линии — привязки (задача к цели, заметка к цели или задаче), общие теги и упоминания [[...]] в тексте заметок.';

  @override
  String get graphHint3 =>
      'Зум — щипком, перемещение — перетаскиванием. Тап по узлу открывает карточку.';

  @override
  String get graphExpand => 'Развернуть на весь экран';

  @override
  String get homeCustomize => 'Настроить главный экран';

  @override
  String get homeCustomizeHint =>
      'Перетаскивайте блоки за ручку, пользуйтесь стрелками или скрывайте ненужное. Порядок сохраняется на этом устройстве.';

  @override
  String get homeCustomizeDone => 'Готово';

  @override
  String get homeHiddenWidgets => 'Скрытые блоки';

  @override
  String get homeNoHiddenWidgets => 'Все блоки включены';

  @override
  String get settingsRecoveryWeek => 'Неделя разгрузки автоматически';

  @override
  String get settingsRecoveryWeekHint =>
      'Пятая неделя 35-дневного цикла — без штрафов и с меньшей нормой.';

  @override
  String get homeResetLayout => 'Сбросить порядок';

  @override
  String homeHideWidget(String title) {
    return 'Скрыть «$title»';
  }

  @override
  String homeShowWidget(String title) {
    return 'Показать «$title»';
  }

  @override
  String get homeMoveUp => 'Переместить выше';

  @override
  String get homeMoveDown => 'Переместить ниже';

  @override
  String get statsWeek => 'Неделя';

  @override
  String get statsBestStreak => 'Серия';

  @override
  String get statsActiveDays => 'Активно дней';

  @override
  String get statsGoalsAvg => 'Цели';

  @override
  String get statsLevel => 'Уровень';

  @override
  String get statsLevel1 => 'Новичок';

  @override
  String get statsLevel2 => 'В темпе';

  @override
  String get statsLevel3 => 'Устойчивый';

  @override
  String get statsLevel4 => 'Мастер';

  @override
  String get statsLevelHintTitle => 'Как работает прокачка';

  @override
  String get statsLevelHint =>
      'XP даются за выполненные задачи (10), подзадачи (2), привычки (5), этапы целей (15) и закрытые цели (100). Пропуск обязательных привычек и просрочка задач снимают немного XP или расходуют «щит дисциплины»; общий XP не уходит ниже нуля. Пятая неделя цикла — неделя разгрузки, без штрафов.';

  @override
  String get statsNoData =>
      'Пока мало данных — статистика появится вместе с активностью.';

  @override
  String get gamificationTitle => 'Прокачка';

  @override
  String get gamStatsOpen => 'Прокачка и достижения';

  @override
  String gamLevelLabel(int level) {
    return 'Уровень $level';
  }

  @override
  String gamXpToNext(int level, int xp) {
    return 'до уровня $level: $xp XP';
  }

  @override
  String gamRhythm(int count) {
    return '$count дн. ритма';
  }

  @override
  String get gamShields => 'Щиты дисциплины';

  @override
  String get gamReturnBonus => '×2 XP за возвращение';

  @override
  String gamSeasonWeek(int week) {
    return 'Сезон: неделя $week из 5';
  }

  @override
  String gamSeasonDay(int day) {
    return 'День $day из 35';
  }

  @override
  String get gamSeasonHint =>
      'Пятая неделя цикла — неделя разгрузки: без штрафов и со сниженной нормой.';

  @override
  String get gamRecovery => 'Неделя разгрузки';

  @override
  String get gamRecoveryHint =>
      'Штрафы выключены, норма снижена. Отдохни и вернись с силами.';

  @override
  String get gamRestTitle => 'Выгорание';

  @override
  String get gamRestHint =>
      'Не в форме? Заморозь штрафы на сегодня — прогресс не потеряется.';

  @override
  String get gamRestButton => 'День отдыха / Болею';

  @override
  String get gamRestConfirm =>
      'Заморозить сегодня штрафы? Прогресс сохранится.';

  @override
  String get gamRestActive => 'Сегодня — день отдыха, штрафы заморожены';

  @override
  String get gamRestUndo => 'Отменить';

  @override
  String get gamAchievements => 'Достижения';

  @override
  String get gamUnlocked => 'Получено!';

  @override
  String get gamHistory => 'История XP';

  @override
  String get gamNoEvents => 'Пока пусто — закрывай дела и зарабатывай XP.';

  @override
  String get achFirstTask => 'Первый шаг';

  @override
  String get achFirstTaskDesc => 'Первая выполненная задача';

  @override
  String get achRhythm7 => 'Ритм недели';

  @override
  String get achRhythm7Desc => '7 дней подряд с привычками';

  @override
  String get achLevel5 => 'Уровень 5';

  @override
  String get achLevel5Desc => 'Прокачайся до уровня 5';

  @override
  String get achFirstGoal => 'Цель закрыта';

  @override
  String get achFirstGoalDesc => 'Первая выполненная цель';

  @override
  String get achComeback => 'Возвращение';

  @override
  String get achComebackDesc => '×2 XP после паузы от 3 дней';

  @override
  String get achFirstSeason => 'Первый сезон';

  @override
  String get achFirstSeasonDesc => 'Пройди 4 недели цикла';

  @override
  String get gamEventTask => 'Задача выполнена';

  @override
  String get gamEventTaskUndo => 'Задача возвращена';

  @override
  String get gamEventSubtask => 'Подзадача выполнена';

  @override
  String get gamEventSubtaskUndo => 'Подзадача возвращена';

  @override
  String get gamEventHabit => 'Привычка выполнена';

  @override
  String get gamEventHabitUndo => 'Отметка привычки снята';

  @override
  String get gamEventMilestone => 'Этап цели выполнен';

  @override
  String get gamEventMilestoneUndo => 'Этап цели возвращён';

  @override
  String get gamEventGoal => 'Цель выполнена';

  @override
  String get gamEventGoalUndo => 'Цель возвращена';

  @override
  String get gamEventPenalty => 'Штраф за пропуски';

  @override
  String get gamEventShield => 'Щит спас от штрафа';

  @override
  String get gamEventRest => 'День отдыха';

  @override
  String get close => 'Закрыть';

  @override
  String get activityLevel0 => 'Пусто';

  @override
  String get activityLevel1 => 'Мало';

  @override
  String get activityLevel2 => 'Есть';

  @override
  String get activityLevel3 => 'Нормально';

  @override
  String get activityLevel4 => 'Много';

  @override
  String homeHabitsCompleted(int count) {
    return 'Выполнено привычек: $count';
  }

  @override
  String get homeNoHabitsThatDay => 'В этот день ещё не было привычек';

  @override
  String get habitStatusNotScheduled => 'Не запланировано';

  @override
  String get habitStatusMissed => 'Не выполнено';

  @override
  String get notesSortLabel => 'Сортировка';

  @override
  String get notesSortUpdated => 'По обновлению';

  @override
  String get notesSortCreated => 'По созданию';

  @override
  String get notesSortTitle => 'По названию';

  @override
  String get notesTagAll => 'Все теги';

  @override
  String get notesSearchHint => 'Поиск по тексту и #тегам';

  @override
  String get notesNothingFound => 'Ничего не найдено';

  @override
  String tasksSubtasksProgress(int done, int total) {
    return '$done/$total пунктов';
  }

  @override
  String get tasksSubtasksShow => 'Показать подзадачи';

  @override
  String get tasksSubtasksHide => 'Скрыть подзадачи';

  @override
  String tasksSubtasksSummary(int done, int total, int percent) {
    return 'Выполнено $done из $total · $percent%';
  }

  @override
  String get taskPin => 'Закрепить';

  @override
  String get taskUnpin => 'Открепить';

  @override
  String get settingsCustomization => 'Кастомизация';

  @override
  String get settingsCustomizationHint =>
      'Сохраняй свои палитры и подбирай шрифт под себя';

  @override
  String get settingsCustomPalette => 'Кастомная палитра';

  @override
  String get settingsUseCustomColors => 'Использовать свои цвета';

  @override
  String get settingsColors => 'Цвета';

  @override
  String get colorPrimary => 'Основной';

  @override
  String get colorSecondary => 'Вторичный';

  @override
  String get colorTertiary => 'Третичный';

  @override
  String get colorBackground => 'Фон';

  @override
  String get settingsResetPalette => 'Сбросить к встроенным';

  @override
  String get settingsMyPalettes => 'Мои палитры';

  @override
  String get settingsSavePalette => 'Сохранить палитру';

  @override
  String get settingsPalettesEmpty =>
      'Здесь появятся сохранённые сочетания цветов и шрифтов';

  @override
  String get settingsFont => 'Шрифт';

  @override
  String get settingsFontSystem => 'Системный';

  @override
  String get settingsPaletteName => 'Название';

  @override
  String get settingsPaletteNameHint => 'Например, Ночной лес';

  @override
  String settingsPickColor(String label) {
    return 'Выбрать $label';
  }

  @override
  String get settingsNotifications => 'Уведомления';

  @override
  String get settingsRemindersTitle => 'Напоминания о задачах и событиях';

  @override
  String get settingsRemindersSubtitle =>
      'За 10 минут до событий и утром о задачах';

  @override
  String get settingsWeeklyReport => 'Итог недели';

  @override
  String get settingsWeeklyReportHint =>
      'Воскресенье вечером — как прошла неделя';

  @override
  String get reportTitle => 'Итог недели';

  @override
  String reportBody(int percent, int done) {
    return 'Привычки $percent% · задач $done за неделю';
  }

  @override
  String get settingsCheckReminders => 'Проверить напоминания';

  @override
  String get priorityHigh => 'Высокая';

  @override
  String get priorityMedium => 'Средняя';

  @override
  String get priorityLow => 'Низкая';

  @override
  String get emptyLabel => 'Пусто';

  @override
  String calendarTaskLabel(String priority) {
    return 'Задача · $priority';
  }

  @override
  String get calendarEventLabel => 'Событие';

  @override
  String get calendarEventsLabel => 'События';

  @override
  String get actionEdit => 'Редактировать';

  @override
  String get calendarNewEvent => 'Новое событие';

  @override
  String get calendarEditEvent => 'Редактировать событие';

  @override
  String get calendarTimeOptional => 'Время (необязательно)';

  @override
  String get calendarDescriptionOptional => 'Описание (необязательно)';

  @override
  String get calendarImportance => 'Важность';

  @override
  String get goalEditTitle => 'Редактировать цель';

  @override
  String get goalReached => 'Цель достигнута';

  @override
  String get goalNewTitle => 'Новая цель';

  @override
  String get goalTitleLabel => 'Название цели';

  @override
  String get goalTitleRequired => 'Введите название';

  @override
  String get goalDescriptionLabel => 'Описание / мотивация';

  @override
  String get goalTargetLabel => 'Целевое значение';

  @override
  String get goalUnitLabel => 'Единица';

  @override
  String get goalUnitRequired => 'Укажите единицу';

  @override
  String get goalPlanTitle => 'План и декомпозиция';

  @override
  String get goalTemplate => 'Шаблон цели';

  @override
  String get goalDue => 'Срок';

  @override
  String get goalClearDue => 'Очистить срок';

  @override
  String get goalIcon => 'Иконка';

  @override
  String get goalTplMetric => 'Метрика успешности';

  @override
  String get goalTplMetricText => 'Как я пойму, что цель достигнута?';

  @override
  String get goalTplSteps => 'Шаги на неделю';

  @override
  String goalTplStep(int index) {
    return 'Шаг $index';
  }

  @override
  String get goalTplResources => 'Ресурсы и препятствия';

  @override
  String get goalTplResourcesText => 'Что уже есть и что нужно найти';

  @override
  String get goalTargetInvalid => 'Введите число больше нуля';

  @override
  String get goalPickDate => 'Выбрать дату';

  @override
  String get goalsEmpty => 'Пока нет целей. Добавь первую.';

  @override
  String get taskNoDate => 'Без даты';

  @override
  String get taskEditTitle => 'Редактировать задачу';

  @override
  String get taskSaveButton => 'Сохранить задачу';

  @override
  String get taskTitleRequired => 'Введи название задачи';

  @override
  String get taskDetailsLabel => 'Описание, ссылки и детали';

  @override
  String get taskAddTime => 'Добавить время';

  @override
  String get taskRemoveDate => 'Убрать дату';

  @override
  String get taskImportance => 'Важность';

  @override
  String get taskRepeatLabel => 'Повторять';

  @override
  String get taskRepeatNever => 'Не повторять';

  @override
  String get taskRepeatDaily => 'Каждый день';

  @override
  String get taskRepeat2Days => 'Каждые 2 дня';

  @override
  String get taskRepeatWeekly => 'Каждую неделю';

  @override
  String get taskRepeat2Weeks => 'Каждые 2 недели';

  @override
  String get taskRepeatMonthly => 'Каждый месяц';

  @override
  String get taskTagsLabel => 'Теги через запятую';

  @override
  String get taskTagsHint => 'работа, здоровье, срочно';

  @override
  String get taskPinLabel => 'Закрепить задачу';

  @override
  String get taskSubtasks => 'Подзадачи';

  @override
  String get taskAddItem => 'Добавить пункт';

  @override
  String taskItemHint(int index) {
    return 'Пункт $index';
  }

  @override
  String get taskRemoveItem => 'Удалить пункт';

  @override
  String get iconLabel => 'Иконка';

  @override
  String get noteCategoryNote => 'Заметка';

  @override
  String get iconSchool => 'Учёба';

  @override
  String get iconWorkout => 'Тренировки';

  @override
  String get iconWork => 'Работа';

  @override
  String get iconPersonal => 'Личное';

  @override
  String get noteTagsLabel => 'Теги';

  @override
  String get noteToolbarTodo => 'Чекбокс';

  @override
  String get noteToolbarHeading => 'Заголовок';

  @override
  String get noteToolbarList => 'Список';

  @override
  String get noteToolbarTag => 'Тег';

  @override
  String get noteToolbarLink => 'Привязать к цели или задаче';

  @override
  String get noteTagAdd => 'Добавить тег';

  @override
  String get noteTagAddHint => 'Название тега';

  @override
  String get noteLinkChoose => 'Привязать заметку';

  @override
  String get noteLinkGoal => 'Цель';

  @override
  String get noteLinkTask => 'Задача';

  @override
  String get noteLinkClear => 'Убрать привязку';

  @override
  String get noteFieldHint => 'Пишите…';

  @override
  String get noteTagsHint => 'учеба, проект, идеи';

  @override
  String noteLinkNotCreated(String title) {
    return 'Заметка «$title» ещё не создана';
  }

  @override
  String get noteLinks => 'Ссылки';

  @override
  String get noteBacklinks => 'Обратные ссылки';

  @override
  String get habitWhyLabel => 'Зачем эта привычка и как её выполнять';

  @override
  String get habitStructureTitle => 'Структура и заметки';

  @override
  String get habitItemsTitle => 'Пункты привычки';

  @override
  String habitItemHint(int index) {
    return 'Например: разминка $index';
  }

  @override
  String get blockText => 'Текст';

  @override
  String get blockHeading1 => 'Заголовок 1';

  @override
  String get blockHeading2 => 'Заголовок 2';

  @override
  String get blockBullet => 'Список';

  @override
  String get blockTodo => 'Чек-бокс';

  @override
  String get blockHint => 'Пиши здесь. [[Ссылки]] и #теги поддерживаются';

  @override
  String get blockSettings => 'Настройки блока';

  @override
  String get blockMoveUp => 'Переместить выше';

  @override
  String get blockMoveDown => 'Переместить ниже';

  @override
  String get blockDelete => 'Удалить блок';

  @override
  String get notificationTaskToday => 'Задача на сегодня';

  @override
  String get notificationEventSoon => 'Событие скоро';

  @override
  String get notificationEvent => 'Событие';

  @override
  String get notificationChannelName => 'Задачи и напоминания';

  @override
  String get notificationChannelDescription => 'Напоминания о делах и событиях';

  @override
  String get historyTopHabitsTitle => 'Топ привычек (30 дней)';

  @override
  String get historyTitle => 'История';

  @override
  String get historyYesterday => 'Вчера';

  @override
  String get historyWeekAgo => 'Неделю назад';

  @override
  String get historyPickDate => 'Выбрать дату';

  @override
  String historyHabitsLine(int done, int due) {
    return 'Привычки: $done из $due';
  }

  @override
  String historyTasksLine(int count) {
    return 'Выполнено задач: $count';
  }

  @override
  String historyNotesLine(int count) {
    return 'Изменено заметок: $count';
  }

  @override
  String historyGoalsLine(int count) {
    return 'Обновлено целей: $count';
  }

  @override
  String get historyEmpty => 'В этот день ничего не отмечено';

  @override
  String get historyComparePrevious => 'Сравнение с предыдущим днём';

  @override
  String get historyCompareWeek => 'Сравнение с неделей назад';

  @override
  String get historyDiffHabits => 'Привычки';

  @override
  String get historyDiffTasks => 'Задачи';

  @override
  String get historyDiffNotes => 'Заметки';

  @override
  String get historyDiffGoals => 'Цели';

  @override
  String get historyDoneTasksTitle => 'Выполненные задачи';

  @override
  String get historyDoneHabitsTitle => 'Выполненные привычки';

  @override
  String get goalCategoryLabel => 'Папка';

  @override
  String get goalCategoryYear => 'Год';

  @override
  String get goalCategoryMonth => 'Месяц';

  @override
  String get goalCategoryDream => 'Мечта';

  @override
  String get noteFolderLabel => 'Папка';

  @override
  String get noteFolderIdeas => 'Идеи';

  @override
  String get noteFolderJournal => 'Дневник';

  @override
  String get noteFolderKnowledge => 'Знания';

  @override
  String tasksShowDone(int count) {
    return 'Показать выполненные ($count)';
  }

  @override
  String get tasksHideDone => 'Скрыть выполненные';

  @override
  String get historyLastDays => 'Последние 14 дней';

  @override
  String historyDayRow(int done, int due, int tasks, int notes, int goals) {
    return 'Привычки $done/$due · Задачи $tasks · Заметки $notes · Цели $goals';
  }

  @override
  String get notificationHabitTitle => 'Время для привычки';

  @override
  String get remindMorningTime => 'Утреннее напоминание о задачах';

  @override
  String get remindWeekdays => 'Дни напоминаний';

  @override
  String get remindEventOffset => 'Напоминать о событиях';

  @override
  String get remindAtTime => 'В момент начала';

  @override
  String remindMinutes(int count) {
    return 'За $count мин';
  }

  @override
  String get remindHour => 'За 1 час';

  @override
  String get remindDay => 'За день';

  @override
  String get remindDefaultLabel => 'По умолчанию';

  @override
  String get remindOff => 'Не напоминать';

  @override
  String get remindLabel => 'Напоминание';

  @override
  String get habitReminderLabel => 'Напоминание';

  @override
  String get habitReminderOff => 'Выключено';

  @override
  String get syncFull => 'Полная синхронизация';

  @override
  String get syncFullHint =>
      'Заново скачать все данные с сервера и отправить локальные изменения';

  @override
  String get settingsWidgetTitle => 'Виджет на главный экран';

  @override
  String get settingsWidgetHint =>
      'Добавь виджет Life Tracker на главный экран: долгое нажатие на рабочем столе → Виджеты. Он показывает ближайшие задачи и прогресс привычек.';

  @override
  String get settingsWidgetRefresh => 'Обновить виджет';

  @override
  String get filterAll => 'Все';

  @override
  String get goalsFolderEmpty => 'В этой папке пока нет целей';

  @override
  String get notesFolderEmpty => 'В этой папке пока нет заметок';

  @override
  String get actionDecrease => 'Уменьшить';

  @override
  String get actionIncrease => 'Увеличить';

  @override
  String get habitFolderLabel => 'Папка';

  @override
  String get habitFolderHealth => 'Здоровье';

  @override
  String get habitFolderWork => 'Работа';

  @override
  String get habitFolderStudy => 'Учёба';

  @override
  String get habitFolderHome => 'Дом';

  @override
  String get habitFolderPersonal => 'Личное';

  @override
  String get habitsFolderEmpty => 'В этой папке пока нет привычек';

  @override
  String get historyChartTitle => 'Последние 14 дней';

  @override
  String get historyNoPlan => 'На этот день ничего не запланировано';

  @override
  String get historyVsYesterday => 'Относительно вчера';

  @override
  String get historyVsWeekAgo => 'Относительно недели назад';

  @override
  String historyDaySentence(int done, int total, int percent) {
    return 'Выполнено $done из $total ($percent%)';
  }

  @override
  String get calendarTimeInvalid => 'Время должно быть в формате ЧЧ:ММ';

  @override
  String get checkinValueLabel => 'Значение за день';

  @override
  String get checkinHint =>
      'Короткое нажатие — отметить день. Долгое — значение или заморозка.';

  @override
  String get settingsDataTitle => 'Данные';

  @override
  String get settingsDataHint =>
      'Экспортируйте полную копию привычек, задач, заметок, целей и событий в файл JSON. Импорт объединяет данные из копии, не затирая более свежие локальные правки.';

  @override
  String get backupExport => 'Экспортировать копию';

  @override
  String get backupImport => 'Импортировать из копии';

  @override
  String get backupExported => 'Резервная копия сохранена';

  @override
  String get backupExportFailed => 'Не удалось сохранить файл копии';

  @override
  String get backupInvalidFile =>
      'Файл не похож на резервную копию Life Tracker';

  @override
  String get backupImportFailed => 'Не удалось импортировать данные';

  @override
  String get backupImportTitle => 'Импортировать копию?';

  @override
  String get backupImportHint =>
      'Записи из файла будут объединены с существующими. Более свежие локальные правки имеют приоритет.';

  @override
  String backupImported(int count) {
    return 'Импортировано записей: $count';
  }

  @override
  String get backupExportCsv => 'Экспорт CSV-сводки';

  @override
  String get checkinSheetTitle => 'Чек-ин дня';

  @override
  String get checkinMood => 'Настроение';

  @override
  String get checkinEnergy => 'Энергия';

  @override
  String get checkinSleep => 'Сон, часы';

  @override
  String get checkinNoteLabel => 'Заметка дня';

  @override
  String get checkinNoteHint => 'Пара слов о том, как прошёл день';

  @override
  String get checkinHabitsSection => 'Привычки дня';

  @override
  String get settingsDayTitle => 'День';

  @override
  String get settingsDayEndTitle => 'День заканчивается в';

  @override
  String get settingsDayEndHint =>
      'Записи, сделанные ночью раньше этого времени, относятся к предыдущему логическому дню.';

  @override
  String get habitsFreezeLimit => 'Заморозок в неделю';

  @override
  String get habitsFreezeLimitHint =>
      'Замороженный день не рвёт серию. Заморозить можно любой день текущей недели: долгое нажатие в календаре привычки.';

  @override
  String get reviewTitle => 'Итоги недели';

  @override
  String reviewSentence(int done, int due, int tasks) {
    return 'Привычек $done/$due, выполнено задач: $tasks';
  }

  @override
  String get reviewBestDay => 'Лучший день';

  @override
  String get reviewNoData => 'На этой неделе пока ничего не запланировано';

  @override
  String get reviewNoPrev => 'нет данных';

  @override
  String get heatmapYearTitle => 'Год по дням';

  @override
  String get insightsTitle => 'Инсайты';

  @override
  String insightsNotEnough(int count, int min) {
    return 'Пока мало данных: чек-ины за $count из $min дней';
  }

  @override
  String get insightsNone => 'Заметных закономерностей в данных пока нет.';

  @override
  String insightSleepMoodUp(String diff) {
    return 'В дни с большим сном настроение в среднем выше на $diff';
  }

  @override
  String insightSleepMoodDown(String diff) {
    return 'В дни с большим сном настроение в среднем ниже на $diff';
  }

  @override
  String insightSleepEnergyUp(String diff) {
    return 'В дни с большим сном энергии в среднем больше на $diff';
  }

  @override
  String insightSleepEnergyDown(String diff) {
    return 'В дни с большим сном энергии в среднем меньше на $diff';
  }

  @override
  String insightHabitsMoodUp(String diff) {
    return 'В дни, когда выполнены все привычки, настроение выше на $diff';
  }

  @override
  String insightHabitsMoodDown(String diff) {
    return 'В дни, когда выполнены все привычки, настроение ниже на $diff';
  }

  @override
  String insightHabitsEnergyUp(String diff) {
    return 'В дни, когда выполнены все привычки, энергии больше на $diff';
  }

  @override
  String insightHabitsEnergyDown(String diff) {
    return 'В дни, когда выполнены все привычки, энергии меньше на $diff';
  }

  @override
  String get paletteTitle => 'Быстрые действия';

  @override
  String get paletteSearchHint => 'Начните вводить команду…';

  @override
  String get paletteEmpty => 'Ничего не найдено';

  @override
  String get paletteGoTo => 'Открыть';

  @override
  String get paletteShortcutHint => 'Ctrl+K';

  @override
  String get settingsSectionDay => 'День и прогресс';

  @override
  String get settingsSectionAppearance => 'Внешний вид';

  @override
  String get settingsSectionSync => 'Синхронизация';

  @override
  String get settingsSectionData => 'Данные и бэкап';

  @override
  String get settingsSectionAbout => 'О приложении';

  @override
  String get settingsIncludeHabits => 'Считать привычки в прогрессе дня';

  @override
  String get settingsIncludeHabitsHint =>
      'Выполненные привычки идут в дневной процент наравне с задачами';

  @override
  String get settingsFocusLimit => 'Лимит главного фокуса дня';

  @override
  String get settingsFocusLimitHint =>
      'Сколько задач показывать в списке «сегодня»';

  @override
  String get settingsPermUnknown => 'Разрешение на уведомления: неизвестно';

  @override
  String get settingsPermGranted => 'Разрешение на уведомления выдано';

  @override
  String get settingsPermDenied => 'Уведомления заблокированы в Android';

  @override
  String get settingsPermHint =>
      'Включите их для Life Tracker в системных настройках';

  @override
  String get settingsPermRequest => 'Запросить';

  @override
  String get settingsPermOpen => 'Системные настройки';

  @override
  String get checkinMorning => 'Утреннее напоминание о чек-ине';

  @override
  String get checkinEvening => 'Вечернее напоминание о чек-ине';

  @override
  String get settingsTimeTitle => 'Время';

  @override
  String get settingsQuietHours => 'Тихие часы («Не беспокоить»)';

  @override
  String get settingsQuietFrom => 'С';

  @override
  String get settingsQuietTo => 'До';

  @override
  String get settingsTestNotification => 'Тестовое уведомление';

  @override
  String get settingsCompactCards => 'Компактные карточки';

  @override
  String get settingsGitHub => 'GitHub-репозиторий';

  @override
  String get checkinMorningTitle => 'Утренний чек-ин';

  @override
  String get checkinMorningBody => '15 секунд: настроение, энергия, сон';

  @override
  String get checkinEveningTitle => 'Вечерний чек-ин';

  @override
  String get checkinEveningBody => 'Успей заполнить чек-ин дня';

  @override
  String get testNotificationTitle => 'Тестовое уведомление';

  @override
  String get testNotificationBody => 'Уведомления работают! Так они выглядят.';

  @override
  String get remindCustom => 'Своё время…';

  @override
  String get remindCustomMinutesLabel => 'Минут до события';

  @override
  String get remindMinutesSuffix => 'мин';

  @override
  String get remindAdd => 'Добавить напоминание';

  @override
  String get remindEmpty => 'Напоминаний нет';

  @override
  String get remindExactTime => 'В точное время';

  @override
  String get remindDelete => 'Удалить напоминание';

  @override
  String get reminderRepeatLabel => 'Повтор напоминания';

  @override
  String get reminderRepeatOnce => 'Разово';

  @override
  String get reminderRepeatDaily => 'Ежедневно';

  @override
  String get reminderRepeatWeekdays => 'Будни';

  @override
  String get reminderRepeatWeekends => 'Выходные';

  @override
  String get reminderRepeatDays => 'Дни недели';

  @override
  String get reminderRepeatInterval => 'Свой интервал';

  @override
  String get reminderIntervalLabel => 'Повторять каждые (минут)';

  @override
  String get taskGoalLabel => 'Цель';

  @override
  String get taskGoalNone => 'Без цели';

  @override
  String get tasksCarryOver => 'Перенести невыполненное на сегодня';

  @override
  String get tasksCarryOverEmpty => 'Просроченных задач нет';

  @override
  String tasksCarriedOver(int count) {
    return 'Перенесено задач: $count';
  }

  @override
  String get tasksSearchHint => 'Поиск задач';

  @override
  String get goalsSearchHint => 'Поиск целей';

  @override
  String get habitDifficultyMin => 'Мин';

  @override
  String get habitDifficultyNorm => 'Норм';

  @override
  String get habitDifficultyMax => 'Макс';

  @override
  String get habitDifficultyLabel => 'Сложность';

  @override
  String get habitDifficultyHint =>
      'Мин — облегчённый день, Норм — обычная норма, Макс — усиленный день';

  @override
  String get habitMinTargetLabel => 'Минимум';

  @override
  String get habitMaxTargetLabel => 'Максимум';

  @override
  String get habitDifficultyInvalid => 'Нужно соблюдать: Мин ≤ Норм ≤ Макс';

  @override
  String get homeMainFocus => 'Главный фокус';

  @override
  String get homeSearchCommandsHint => 'Поиск, команды (Ctrl+K)...';

  @override
  String homeSeasonWeek(int season, int week) {
    return 'Сезон $season • Неделя $week';
  }

  @override
  String get homeRecoveryWeek => 'Неделя разгрузки';

  @override
  String get remindEnable => 'Включить напоминание';

  @override
  String get remindDisable => 'Выключить напоминание';

  @override
  String get goalArchive => 'Архив';

  @override
  String goalLinkedTasks(int count) {
    return 'Задачи цели: $count';
  }

  @override
  String get goalMilestones => 'Этапы';

  @override
  String goalMilestonesProgress(int done, int total) {
    return 'Этапы: $done из $total';
  }

  @override
  String goalMilestonesMore(int count) {
    return 'Ещё $count';
  }

  @override
  String get goalMarkDone => 'Отметить цель выполненной';

  @override
  String get goalMarkNotDone => 'Вернуть цель в работу';

  @override
  String get goalMilestoneOverdue => 'Просрочен';

  @override
  String get goalMilestoneDueToday => 'Сегодня';

  @override
  String get goalMilestonePending => 'В работе';

  @override
  String get goalMilestoneDate => 'Дата этапа';

  @override
  String get goalMilestoneClearDate => 'Убрать дату';

  @override
  String get goalNoMilestones =>
      'Этапов пока нет — добавьте шаги в плане цели.';

  @override
  String get goalDeletedOpen => 'Цель удалена';

  @override
  String get noteToTask => 'Создать задачу';

  @override
  String get noteTaskCreated => 'Задача создана из заметки';
}
