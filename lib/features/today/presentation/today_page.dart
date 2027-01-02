import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:life_tracker/core/app_settings.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/data/database/app_database.dart';
import 'package:life_tracker/features/checkin/presentation/day_checkin_sheet.dart';
import 'package:life_tracker/features/gamification/application/gamification_provider.dart';
import 'package:life_tracker/features/gamification/domain/gamification.dart';
import 'package:life_tracker/features/gamification/presentation/gamification_page.dart';
import 'package:life_tracker/shared/dot_matrix_text.dart';
import 'package:life_tracker/features/goals/application/goal_providers.dart';
import 'package:life_tracker/features/habits/application/habit_providers.dart';
import 'package:life_tracker/features/history/presentation/history_page.dart';
import 'package:life_tracker/features/notes/application/note_providers.dart';
import 'package:life_tracker/features/settings/sync_settings_section.dart';
import 'package:life_tracker/features/sync/sync_controller.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/application/task_providers.dart';
import 'package:life_tracker/features/today/application/home_layout_provider.dart';
import 'package:life_tracker/features/today/domain/activity.dart';
import 'package:life_tracker/features/today/domain/home_layout.dart';
import 'package:life_tracker/features/today/presentation/home_sections.dart';
import 'package:life_tracker/l10n/app_localizations.dart';
import 'package:life_tracker/shared/async_view.dart';

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key, this.onOpenTab, this.onOpenPalette});

  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenPalette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsStreamProvider);
    final logsAsync = ref.watch(habitLogsStreamProvider);
    final slotsAsync = ref.watch(habitSlotsStreamProvider);
    final tasksAsync = ref.watch(tasksStreamProvider);
    final subtasksAsync = ref.watch(taskSubtasksStreamProvider);
    final notesAsync = ref.watch(notesStreamProvider);
    final goalsAsync = ref.watch(goalsStreamProvider);
    ref.watch(todayProvider);

    final habits = habitsAsync.value ?? [];
    final logs = logsAsync.value ?? [];
    final tasks = tasksAsync.value ?? [];
    final notes = notesAsync.value ?? [];
    final goals = goalsAsync.value ?? [];

    return Scaffold(
      body:
          (habitsAsync.isLoading && habits.isEmpty) ||
              (logsAsync.isLoading && logs.isEmpty) ||
              (tasksAsync.isLoading && tasks.isEmpty)
          ? loadingOrError(
              habitsAsync.error ??
                  logsAsync.error ??
                  tasksAsync.error ??
                  notesAsync.error,
            )
          : _TodayBody(
              data: HomeData(
                habits: habits,
                logs: logs,
                slots: slotsAsync.value ?? const <HabitSlot>[],
                tasks: tasks,
                subtasks: subtasksAsync.value ?? const <TaskSubtask>[],
                notes: notes,
                goals: goals,
              ),
              onOpenTab: onOpenTab,
              onOpenPalette: onOpenPalette,
            ),
    );
  }
}

class _TodayBody extends ConsumerStatefulWidget {
  const _TodayBody({
    required this.data,
    required this.onOpenTab,
    this.onOpenPalette,
  });

  final HomeData data;
  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenPalette;

  @override
  ConsumerState<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends ConsumerState<_TodayBody>
    with SingleTickerProviderStateMixin {
  final _search = TextEditingController();
  late final AnimationController _anim;
  bool _customizing = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _search.dispose();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = ref.watch(todayProvider);

    if (_customizing) {
      return SafeArea(
        child: _HomeCustomizeView(
          onDone: () => setState(() => _customizing = false),
        ),
      );
    }

    final wide = MediaQuery.sizeOf(context).width >= 960;
    var layout = ref.watch(homeLayoutProvider);
    // ПК без сохранённой раскладки: дефолт по макету — граф виден,
    // статистика заменена бейджем уровня в шапке.
    if (wide && !ref.read(homeLayoutProvider.notifier).isCustomized) {
      layout = const HomeLayout(
        order: defaultHomeOrder,
        hidden: {HomeWidgetKind.stats},
      );
    }
    final extras = HomeExtras(
      query: _search.text,
      onOpenTab: widget.onOpenTab,
      onOpenPalette: widget.onOpenPalette,
    );

    final searchField = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: scheme.surfaceContainerHigh,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: wide ? l10n.homeSearchCommandsHint : l10n.homeSearchHint,
          prefixIcon: Icon(Icons.search, color: scheme.primary, size: 20),
          suffixIcon: widget.onOpenPalette == null
              ? null
              : IconButton(
                  tooltip: l10n.paletteTitle,
                  onPressed: widget.onOpenPalette,
                  icon: const Icon(Icons.bolt_rounded, size: 20),
                ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (wide)
            _DesktopHeader(
              dateText: _dateText(locale, today).toUpperCase(),
              greeting: _greeting(context),
              search: searchField,
              onCustomize: () => setState(() => _customizing = true),
            )
          else
            FadeTransition(
              opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, -0.02),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: _anim, curve: Curves.easeOut),
                    ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            _dateText(locale, today).toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _greeting(context),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.4,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.homeCustomize,
                          onPressed: () => setState(() => _customizing = true),
                          icon: const Icon(Icons.tune),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const _SyncStaleBanner(),
          if (!wide) ...[
            const SizedBox(height: 12),
            searchField,
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HistoryPage()),
                    ),
                    icon: const Icon(Icons.history),
                    label: Text(l10n.historyTitle),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => showDayCheckInSheet(context, ref),
                    icon: const Icon(Icons.sentiment_satisfied_outlined),
                    label: Text(l10n.checkinSheetTitle),
                  ),
                ),
              ],
            ),
          ],
          if (wide)
            _BentoGrid(
              layout: layout,
              data: widget.data,
              extras: extras,
              ref: ref,
            )
          else
            for (final kind in layout.visible) ...[
              const SizedBox(height: 20),
              buildHomeSection(context, ref, kind, widget.data, extras),
            ],
        ],
      ),
    );
  }

  String _greeting(BuildContext context) {
    final l10n = context.l10n;
    final hour = DateTime.now().hour;
    if (hour < 5) return l10n.greetingNight;
    if (hour < 12) return l10n.greetingMorning;
    if (hour < 18) return l10n.greetingDay;
    return l10n.greetingEvening;
  }

  String _dateText(String locale, DateTime now) {
    final text = DateFormat('EEEE, d MMMM', locale).format(now);
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

/// Bento-сетка ПК: слева прогресс дня, дела и привычки; справа граф,
/// цели и нижний ряд [активность | заметки]. Порядок пользователя
/// применяется внутри колонок.
class _BentoGrid extends StatelessWidget {
  const _BentoGrid({
    required this.layout,
    required this.data,
    required this.extras,
    required this.ref,
  });

  final HomeLayout layout;
  final HomeData data;
  final HomeExtras extras;
  final WidgetRef ref;

  static const _left = {
    HomeWidgetKind.dayProgress,
    HomeWidgetKind.tasks,
    HomeWidgetKind.habits,
  };
  static const _rightOrder = [
    HomeWidgetKind.graph,
    HomeWidgetKind.goals,
    HomeWidgetKind.stats,
  ];
  static const _bottomOrder = [HomeWidgetKind.activity, HomeWidgetKind.notes];

  @override
  Widget build(BuildContext context) {
    final visible = layout.visible;
    final left = [
      for (final kind in visible)
        if (_left.contains(kind)) kind,
    ];
    final right = [
      for (final kind in _rightOrder)
        if (visible.contains(kind)) kind,
    ];
    final bottom = [
      for (final kind in _bottomOrder)
        if (visible.contains(kind)) kind,
    ];

    Widget section(HomeWidgetKind kind) =>
        buildHomeSection(context, ref, kind, data, extras);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final kind in left) ...[
                section(kind),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final kind in right) ...[
                section(kind),
                const SizedBox(height: 16),
              ],
              if (bottom.length == 2)
                LayoutBuilder(
                  builder: (context, constraints) {
                    // В узкой колонке мини-карточки складываются вертикально.
                    if (constraints.maxWidth < 360) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          section(bottom[0]),
                          const SizedBox(height: 12),
                          section(bottom[1]),
                        ],
                      );
                    }
                    // Высота нижнего ряда равна карточке активности:
                    // заметки тянутся на ту же высоту, без пустоты снизу.
                    final cardWidth = (constraints.maxWidth - 12) / 2;
                    final innerWidth = cardWidth - 24;
                    final cellSize = math.max(
                      4.0,
                      (innerWidth - 26 - 3.0 * (activityWeeks - 1)) /
                          activityWeeks,
                    );
                    final heatmapHeight = cellSize * 7 + 18 + 4 + 14;
                    final activityHeight = 44 + 2 + 10 + heatmapHeight;
                    final bottomHeight = math.max(activityHeight, 216.0);
                    return SizedBox(
                      height: bottomHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: section(bottom[0])),
                          const SizedBox(width: 12),
                          Expanded(child: section(bottom[1])),
                        ],
                      ),
                    );
                  },
                )
              else if (bottom.length == 1)
                section(bottom[0]),
            ],
          ),
        ),
      ],
    );
  }
}

/// Шапка ПК в одну строку: дата + dot-matrix приветствие, поиск,
/// бейдж уровня, «История» и белая пилюля чек-ина.
class _DesktopHeader extends ConsumerWidget {
  const _DesktopHeader({
    required this.dateText,
    required this.greeting,
    required this.search,
    required this.onCustomize,
  });

  final String dateText;
  final String greeting;
  final Widget search;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gam = ref.watch(gamificationProvider).value;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  dateText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DotMatrixText(text: greeting),
          ],
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Align(
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: search,
            ),
          ),
        ),
        const SizedBox(width: 16),
        _XpBadge(state: gam),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const HistoryPage())),
          icon: const Icon(Icons.history, size: 18),
          label: Text(l10n.historyTitle),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.onSurface,
            foregroundColor: scheme.surface,
          ),
          onPressed: () => showDayCheckInSheet(context, ref),
          icon: const Icon(Icons.sentiment_satisfied_outlined, size: 18),
          label: Text(l10n.checkinSheetTitle),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: l10n.homeCustomize,
          onPressed: onCustomize,
          icon: const Icon(Icons.tune),
        ),
      ],
    );
  }
}

class _XpBadge extends StatelessWidget {
  const _XpBadge({required this.state});

  final GamificationState? state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = this.state;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const GamificationPage())),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.6)),
        ),
        child: Text(
          state == null
              ? l10n.statsLevel
              : '${l10n.gamLevelLabel(state.level)} • ${state.xp} XP',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Режим кастомизации: блоки можно перетаскивать, двигать стрелками
/// и скрывать; порядок сохраняется на устройстве.
class _HomeCustomizeView extends ConsumerWidget {
  const _HomeCustomizeView({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final layout = ref.watch(homeLayoutProvider);
    final controller = ref.read(homeLayoutProvider.notifier);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.homeCustomize,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onDone,
                      icon: const Icon(Icons.check),
                      label: Text(l10n.homeCustomizeDone),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.homeCustomizeHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        SliverReorderableList(
          itemCount: layout.visible.length,
          onReorder: controller.reorder,
          itemBuilder: (context, index) {
            final kind = layout.visible[index];
            return _CustomizeRow(
              key: ValueKey(kind),
              index: index,
              kind: kind,
              first: index == 0,
              last: index == layout.visible.length - 1,
              onMoveUp: () => controller.move(kind, -1),
              onMoveDown: () => controller.move(kind, 1),
              onHide: () => controller.setHidden(kind, true),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeHiddenWidgets.toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                if (layout.hidden.isEmpty)
                  Text(
                    l10n.homeNoHiddenWidgets,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  Card(
                    margin: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final kind in layout.hidden)
                          ListTile(
                            dense: true,
                            leading: Icon(
                              homeWidgetIcon(kind),
                              color: scheme.onSurfaceVariant,
                            ),
                            title: Text(homeWidgetTitle(context, kind)),
                            trailing: IconButton(
                              tooltip: l10n.homeShowWidget(
                                homeWidgetTitle(context, kind),
                              ),
                              onPressed: () =>
                                  controller.setHidden(kind, false),
                              icon: const Icon(Icons.visibility_outlined),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: controller.reset,
                    icon: const Icon(Icons.restore),
                    label: Text(l10n.homeResetLayout),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomizeRow extends StatelessWidget {
  const _CustomizeRow({
    super.key,
    required this.index,
    required this.kind,
    required this.first,
    required this.last,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onHide,
  });

  final int index;
  final HomeWidgetKind kind;
  final bool first;
  final bool last;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = homeWidgetTitle(context, kind);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.drag_handle,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: ReorderableDelayedDragStartListener(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          homeWidgetIcon(kind),
                          size: 20,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.homeMoveUp,
                onPressed: first ? null : onMoveUp,
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.homeMoveDown,
                onPressed: last ? null : onMoveDown,
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.homeHideWidget(title),
                onPressed: onHide,
                icon: const Icon(Icons.visibility_off_outlined),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncStaleBanner extends ConsumerWidget {
  const _SyncStaleBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(syncSettingsProvider);
    if (!settings.isConfigured) return const SizedBox.shrink();

    final sync = ref.watch(syncControllerProvider);
    if (sync.phase == SyncPhase.running || sync.phase == SyncPhase.ok) {
      return const SizedBox.shrink();
    }
    final hasError = sync.phase == SyncPhase.error;

    final lastOkMs =
        ref.watch(sharedPreferencesProvider).getInt(syncLastOkAtKey) ?? 0;
    final agoMs = DateTime.now().millisecondsSinceEpoch - lastOkMs;
    final dayMs = const Duration(hours: 24).inMilliseconds;
    if (!hasError && lastOkMs != 0 && agoMs < dayMs) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final when = lastOkMs == 0
        ? l10n.syncNeverSynced
        : _syncAgoText(l10n, agoMs);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: hasError
              ? scheme.errorContainer.withValues(alpha: 0.5)
              : scheme.surfaceContainerHigh,
          border: Border.all(
            color: hasError
                ? scheme.error.withValues(alpha: 0.4)
                : scheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Icon(
              hasError ? Icons.sync_problem_outlined : Icons.cloud_off_outlined,
              size: 20,
              color: hasError ? scheme.error : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasError
                        ? syncErrorText(l10n, sync.error!)
                        : l10n.syncStaleTitle,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  if (!hasError)
                    Text(
                      l10n.syncStaleSubtitle(when),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(syncControllerProvider.notifier).syncNow(),
              child: Text(l10n.syncRetry),
            ),
          ],
        ),
      ),
    );
  }
}

String _syncAgoText(AppLocalizations l10n, int agoMs) {
  final hours = agoMs ~/ const Duration(hours: 1).inMilliseconds;
  if (hours < 1) return l10n.syncJustNow;
  if (hours < 48) return l10n.syncAgoHours(hours);
  return l10n.syncAgoDays(hours ~/ 24);
}
