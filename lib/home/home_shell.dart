import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/day_ticker.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/core/notifications/home_widget_service.dart';
import 'package:life_tracker/core/notifications/reminder_scheduler.dart';
import 'package:life_tracker/features/calendar/presentation/calendar_page.dart';
import 'package:life_tracker/features/gamification/presentation/gamification_page.dart';
import 'package:life_tracker/features/graph/presentation/graph_page.dart';
import 'package:life_tracker/features/checkin/presentation/day_checkin_sheet.dart';
import 'package:life_tracker/features/goals/presentation/goals_page.dart';
import 'package:life_tracker/features/habits/presentation/habits_page.dart';
import 'package:life_tracker/features/habits/presentation/habit_form_page.dart';
import 'package:life_tracker/features/history/presentation/history_page.dart';
import 'package:life_tracker/features/notes/presentation/note_editor_page.dart';
import 'package:life_tracker/features/notes/presentation/notes_page.dart';
import 'package:life_tracker/features/settings/settings_page.dart';
import 'package:life_tracker/features/sync/sync_controller.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';
import 'package:life_tracker/features/tasks/presentation/task_editor_page.dart';
import 'package:life_tracker/features/tasks/presentation/tasks_page.dart';
import 'package:life_tracker/features/today/presentation/today_page.dart';
import 'package:life_tracker/l10n/app_localizations.dart';
import 'package:life_tracker/shared/command_palette.dart';

const _panelRadius = 24.0;
const _panelMargin = 12.0;

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _syncIfAuto);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncIfAuto());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _syncIfAuto() {
    // Если процесс был свёрнут через полночь, «сегодня» могло протухнуть:
    // сбрасываем, чтобы все экраны перестроились на актуальный день.
    ref.invalidate(todayProvider);
    ref.read(homeWidgetSyncProvider).applyWidgetToggles();
    if (ref.read(syncSettingsProvider).autoOnStart) {
      ref.read(syncControllerProvider.notifier).syncNow();
    }
  }

  void _select(int index) => setState(() => _index = index);

  List<String> _tabLabels(AppLocalizations l10n) => [
    l10n.navToday,
    l10n.navHabits,
    l10n.navTasks,
    l10n.navCalendar,
    l10n.historyTitle,
    l10n.navGoals,
    l10n.navNotes,
    l10n.navSettings,
  ];

  static const _tabIcons = [
    Icons.home_outlined,
    Icons.repeat,
    Icons.checklist,
    Icons.calendar_month_outlined,
    Icons.history,
    Icons.flag_outlined,
    Icons.sticky_note_2_outlined,
    Icons.settings_outlined,
  ];

  static const _tabSelectedIcons = [
    Icons.home_rounded,
    Icons.repeat_rounded,
    Icons.checklist_rounded,
    Icons.calendar_month_rounded,
    Icons.history_rounded,
    Icons.flag_rounded,
    Icons.sticky_note_2_rounded,
    Icons.settings_rounded,
  ];

  /// Палитра команд: быстрый ввод и навигация из любого места.
  void _openPalette() {
    final l10n = context.l10n;
    final labels = _tabLabels(l10n);
    final navigator = Navigator.of(context);
    final commands = <PaletteCommand>[
      PaletteCommand(
        label: l10n.checkinSheetTitle,
        icon: Icons.sentiment_satisfied_outlined,
        keywords: 'checkin mood day',
        run: () => showDayCheckInSheet(context, ref),
      ),
      PaletteCommand(
        label: l10n.tasksAdd,
        icon: Icons.add_task,
        keywords: 'task',
        run: () => navigator.push(
          MaterialPageRoute(builder: (_) => const TaskEditorPage()),
        ),
      ),
      PaletteCommand(
        label: l10n.habitNewTitle,
        icon: Icons.repeat,
        keywords: 'habit',
        run: () => navigator.push(
          MaterialPageRoute(builder: (_) => const HabitFormPage()),
        ),
      ),
      PaletteCommand(
        label: l10n.gamificationTitle,
        icon: Icons.military_tech_outlined,
        keywords: 'xp level achievements',
        run: () => navigator.push(
          MaterialPageRoute(builder: (_) => const GamificationPage()),
        ),
      ),
      PaletteCommand(
        label: l10n.homeWidgetGraph,
        icon: Icons.account_tree_outlined,
        keywords: 'graph relations links',
        run: () => navigator.push(
          MaterialPageRoute(builder: (_) => const GraphPage()),
        ),
      ),
      PaletteCommand(
        label: l10n.noteNewTitle,
        icon: Icons.note_add_outlined,
        keywords: 'note',
        run: () => navigator.push(
          MaterialPageRoute(builder: (_) => const NoteEditorPage()),
        ),
      ),
      for (var i = 0; i < labels.length; i++)
        PaletteCommand(
          label: '${l10n.paletteGoTo} ${labels[i]}',
          icon: _tabIcons[i],
          keywords: 'go tab $i',
          run: () => _select(i),
        ),
    ];
    showCommandPalette(context, commands: commands);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSchedulerProvider);
    ref.watch(homeWidgetSyncProvider);
    final labels = _tabLabels(context.l10n);

    // Ctrl+K / Cmd+K открывают палитру команд с любого экрана.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openPalette,
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pages = _LazyIndexedStack(
            index: _index,
            children: [
              TodayPage(onOpenTab: _select, onOpenPalette: _openPalette),
              const HabitsPage(),
              const TasksPage(),
              const CalendarPage(),
              const HistoryPage(),
              const GoalsPage(),
              const NotesPage(),
              const SettingsPage(),
            ],
          );
          if (constraints.maxWidth >= 720) {
            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(_panelMargin),
                child: Row(
                  children: [
                    _SideRail(
                      labels: labels,
                      icons: _tabIcons,
                      selectedIcons: _tabSelectedIcons,
                      selectedIndex: _index,
                      onSelected: _select,
                      onOpenPalette: _openPalette,
                    ),
                    const SizedBox(width: _panelMargin),
                    Expanded(child: pages),
                  ],
                ),
              ),
            );
          }
          return Scaffold(
            body: pages,
            bottomNavigationBar: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: _FloatingNavBar(
                child: _BottomIconBar(
                  labels: labels,
                  icons: _tabIcons,
                  selectedIcons: _tabSelectedIcons,
                  selectedIndex: _index,
                  onSelected: _select,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Плавающая капсульная панель навигации: мягкая тень, блюр фона
/// и «таблетка» активного пункта.
class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const radius = Radius.circular(64);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: scheme.brightness == Brightness.dark ? 0.5 : 0.16,
            ),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh.withValues(alpha: 0.78),
              borderRadius: const BorderRadius.all(radius),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.8),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BottomIconBar extends StatelessWidget {
  const _BottomIconBar({
    required this.labels,
    required this.icons,
    required this.selectedIcons,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final List<IconData> icons;
  final List<IconData> selectedIcons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          for (var i = 0; i < icons.length; i++)
            Expanded(
              child: Tooltip(
                message: labels[i],
                child: Semantics(
                  selected: i == selectedIndex,
                  button: true,
                  label: labels[i],
                  child: InkWell(
                    onTap: () => onSelected(i),
                    borderRadius: BorderRadius.circular(22),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      height: 44,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == selectedIndex
                            ? scheme.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Icon(
                        i == selectedIndex ? selectedIcons[i] : icons[i],
                        size: 22,
                        color: i == selectedIndex
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.labels,
    required this.icons,
    required this.selectedIcons,
    required this.selectedIndex,
    required this.onSelected,
    required this.onOpenPalette,
  });

  final List<String> labels;
  final List<IconData> icons;
  final List<IconData> selectedIcons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onOpenPalette;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _FloatingPanel(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: '${l10n.paletteTitle} · Ctrl+K',
              child: IconButton(
                onPressed: onOpenPalette,
                icon: const Icon(Icons.bolt_rounded),
              ),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < labels.length; i++)
              _RailItem(
                label: labels[i],
                icon: icons[i],
                selectedIcon: selectedIcons[i],
                selected: i == selectedIndex,
                onTap: () => onSelected(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 64,
            height: 52,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.secondaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingPanel extends StatelessWidget {
  const _FloatingPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(_panelRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

/// IndexedStack, который строит дочерние страницы лениво: страница собирается
/// при первом открытии вкладки и дальше сохраняет состояние.
class _LazyIndexedStack extends StatefulWidget {
  const _LazyIndexedStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<_LazyIndexedStack> {
  final _visited = <int>{};

  @override
  void initState() {
    super.initState();
    _visited.add(widget.index);
  }

  @override
  void didUpdateWidget(_LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _visited.contains(i) ? widget.children[i] : const SizedBox.shrink(),
      ],
    );
  }
}
