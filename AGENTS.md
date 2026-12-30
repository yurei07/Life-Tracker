# Life Tracker — notes for agents

Personal tracker for habits, tasks, goals and notes. One codebase for Linux desktop and Android.

Stack: Flutter / Dart (`sdk: ^3.13.7`, CI uses Flutter 3.50.1), Riverpod 3, Drift + SQLite, `intl`. Sync server is stdlib-only Python (`server/`).

## Commands

```bash
flutter pub get
flutter analyze --no-fatal-infos     # CI gate: errors/warnings fail, infos are allowed
flutter test                         # CI gate
flutter run -d linux                 # desktop
flutter build apk --release          # Android

dart run build_runner build --delete-conflicting-outputs   # only after editing lib/data/database/app_database.dart
flutter gen-l10n                                             # only after editing lib/l10n/app_*.arb
```

Generated files are committed: `lib/data/database/app_database.g.dart`, `lib/l10n/app_localizations*.dart`. Do not hand-edit them.

Release: bump `version` in `pubspec.yaml` and the hard-coded version string in `lib/features/settings/settings_page.dart` (About section), tag `vX.Y.Z`, push the tag.

## Map

- `lib/main.dart` → `lib/app.dart` (theme, locale) → `lib/home/home_shell.dart` (8 tabs: Today, Habits, Tasks, Calendar, History, Goals, Notes, Settings; command palette on Ctrl+K).
- `lib/core/`
  - `dates.dart` — `dayKey`, `parseDayKey`, `addDays`, `startOfWeek`, `logicalDayOf`.
  - `notifications/reminder_entries.dart` — the multi-reminder list (offset or exact time, JSON in `remindersJson`); `remindersJson == null` means the legacy single reminder via `reminderMinutes`.
  - `day_ticker.dart` — `todayProvider` (logical "today", re-evaluates at the day boundary).
  - `app_settings.dart` — SharedPreferences-backed settings providers (`dayEndShiftProvider`, `focusLimitProvider`, `localeProvider`, …).
  - `notifications/` — reminders: pure rules in `reminder_rules.dart`, scheduling in `reminder_scheduler.dart`, Android home widget snapshot.
  - `theme/`, `l10n.dart` (`context.l10n`).
- `lib/data/database/app_database.dart` — all tables and migrations (schema v19).
- `lib/features/<name>/` — `domain/` (pure logic, tested), `application/` (providers), `data/` (repositories), `presentation/` (pages).
  - `today/` — the home screen is modular: `presentation/today_page.dart` (page, fixed header, customize mode), `presentation/home_sections.dart` (widget builders per `HomeWidgetKind`), `presentation/home_cards.dart` (shared cards), `application/home_layout_provider.dart` (order/visibility, persisted in SharedPreferences as `home.layout.v1`), `domain/home_layout.dart`, `domain/day_progress.dart`, `domain/activity.dart`, `domain/quick_stats.dart` (level + quick stats).
  - `habits/` — `domain/habit_logic.dart` (`isDueOn`, `isCompleted`, streaks, `HabitDifficulty` min/norm/max + `effectiveTarget`).
  - `history/` — `domain/history_logic.dart` (`DaySummary`, `taskCompletionDay`, weekly review).
  - `goals/` — `domain/goal_steps.dart` (percent/step/milestones, pure), `presentation/goal_card.dart` (compact for home, full for the list), `presentation/goal_detail_page.dart` (milestone timeline), `presentation/goal_widgets.dart` (ring, done checkbox, progress controls, linked tasks, timeline).
  - `tasks/` — `presentation/task_subtasks.dart` (`TaskSubtaskList`: progress "X/Y · %" + expandable checkboxes, reused on home and the tasks page).
  - `gamification/` — `domain/gamification.dart` (XP rules, levels, seasons, shields — pure), `data/xp_repository.dart` (the LOCAL `xp_events` table), `application/xp_service.dart` (hooks + settlement + rest day) and `gamification_provider.dart`, `presentation/gamification_page.dart`. XP is per-device: `xp_events` is never synced or backed up, like the home layout.
  - `notes/` — `presentation/note_field.dart` (fast seamless block editor with interactive checkboxes; the editor toolbar drives it via `GlobalKey<NoteFieldState>`). Notes link to a goal/task via `linkedGoalId`/`linkedTaskId` (schema v18).
  - `graph/` — `domain/graph_builder.dart` (nodes/edges/layout, pure, tested), `presentation/graph_view.dart` (Nothing-OS canvas, compact + interactive modes), `presentation/graph_page.dart` (full screen; entry from the home widget and the command palette).
  - `calendar/` — `domain/day_agenda.dart` (pure day selection: day + query + priority, stable sort; event query matches title OR body), `presentation/calendar_page.dart` (>= 960: split-view — month card with legend left, day agenda card with add button right, no FAB; mobile: single column + FAB).
  - `insights/`, `checkin/`, `notes/`, `backup/` (JSON + CSV), `sync/`, `settings/`.
- Phone navigation is a floating capsule bar (`home_shell.dart`, `bottomNavigationBar` slot, `extendBody: false`); desktop keeps the side rail.
- `lib/shared/` — reusable widgets (`command_palette.dart`, `undo_delete.dart`, `info_hint.dart`, `dot_matrix_text.dart` — Nothing-OS dot-matrix greeting, …).
- `server/sync_server.py` + systemd units; `.github/workflows/` (CI on push to `main`, APK release on `v*` tags).
- `test/` — one file per domain module; `home_widget_test.dart` covers the home screen.

## Rules

- Days are `YYYY-MM-DD` strings (`dayKey`). Never store or compare days as timestamps.
- "Today" is always `ref.watch(todayProvider)`; never `DateTime.now()` for day math — the "Day ends at" setting shifts night hours to the previous day.
- Soft delete only: records get `deletedAt` + `changedAt` and are never removed physically (sync needs the tombstones). Do not add bulk delete / "reset all data" features — the reset button was removed from Settings on purpose.
- New user-facing strings go into both `lib/l10n/app_en.arb` and `lib/l10n/app_ru.arb`, then regenerate. No hard-coded UI text.
- Pure calculations live in `domain/` and get unit tests; widgets only render.
- Schema changes: bump `schemaVersion`, add a migration step, cover it with a test, keep sync compatibility (`Syncable` repositories).
- Comments and test names in this repo are in Russian; keep that style.

## Graph

Edges: task→goal (`task.goalId`), note→goal/task (`linkedGoalId`/`linkedTaskId`), shared tags (≥2 holders create a `tag:` hub node), `[[...]]` mentions in notes (matched against note titles, goal titles and habit names). Goals are always nodes even without links; isolated tasks/habits/notes are skipped. Layout is deterministic (`graphLayout`, radial by hub) — canvas is fixed-size, the full screen fits it with FittedBox inside InteractiveViewer.

## Reminders, note links and XP

- Calendar events and tasks carry a reminder LIST (`remindersJson`; entries `{"minutes": N}` or `{"time": "HH:MM"}`). Keep the legacy fallback: `remindersJson == null` → schedule from `reminderMinutes`/`reminderRepeat`. Each entry gets its own notification-id range (registry key `'$kind$entryIndex'`).
- Old clients (pre-v18) drop `remindersJson` and note links when re-saving a record — the same mixed-version caveat as milestone dates.
- The recovery week is a setting: `autoRecoveryProvider` (SharedPreferences key `xp.autoRecovery`, default on) read by `XpService` via `xpAutoRecoveryKey`.
- XP: repositories take optional `XpHooks` (wired only through providers, never in tests). Actions record `kind` / `kind_undo` events; `XpService.settle` runs via `gamificationProvider` once per day and is idempotent (pointer `xp.lastSettleDay`; epoch `xp.epochDay` set on first run, so history is never penalized retroactively). Season = 35 days: 4 active weeks + recovery week 5. Shields: 1 per 7 rhythm days (max 5), spent automatically on a penalty day. Total XP floors at 0.

## Home screen widgets and goals

- `HomeWidgetKind`: dayProgress, tasks, goals, habits, notes, activity, stats, graph (placeholder for a future relations graph). Default order/hidden in `defaultHomeOrder` / `defaultHiddenHomeWidgets`; user changes persist locally (never synced). Parsing is tolerant: unknown names dropped, missing kinds re-appended.
- Goal completion is progress-based: `setCompleted(true)` sets progress = target (the goal then moves to Archive), `setCompleted(false)` steps back by one `goalStep` (5 for `%`, else 1). There is no separate completion flag — do not add one.
- Goal milestones are `todo` blocks of the goal plan (`blocksJson`), with an optional `dueDay` field added 2026-12. Old clients keep the text but drop `dueDay` when re-saving the plan — editing plans from mixed app versions may lose milestone dates.
- Task subtasks are togglable from the home screen and the tasks page via `TaskSubtaskList`.
- Habit difficulty (schema v19): `habits.minTarget/maxTarget` (nullable, null → equals `target`) + `difficulty` (`min`/`norm`/`max`, default `norm`). `effectiveTarget(habit)` is the acting counter norm — use it in `isCompleted`, day progress and the activity map, never raw `habit.target`. The home tile chip (`HabitDifficultyChip`) cycles the level via `setDifficulty`; the form edits the thresholds. Sync: `_habitData`/`_applyHabit` carry the fields with tolerant defaults (old payloads → norm/null).
- Desktop home (>= 960px, `today_page.dart`): one-row header (date + `DotMatrixText` greeting | search Ctrl+K | XP badge, History, white check-in pill) and a Bento grid — left column dayProgress/tasks/habits, right column graph/goals/stats plus a bottom row [activity | notes] (stacks vertically under 360px). User widget order applies WITHIN columns; the customize mode is shared with mobile. Without a saved `home.layout.v1` the desktop default shows the graph and hides stats (the header badge replaces it); saved layouts are never overwritten. Mobile (< 960) keeps the single-column layout.
- MIT on the home tasks list: first pinned pending task (fallback: first high-priority) gets the «Главный фокус» label and auto-expanded subtasks on desktop.

## Activity map ("Activity over 12 weeks", Today page)

`computeDayActivity` in `lib/features/today/domain/activity.dart`, rendered by `ActivityHeatmap` in `home_cards.dart`.

- Grid: 12 weeks, Monday to Sunday, ending with the current week; future days are blank.
- Habits: only habits scheduled on that day (daily or by weekdays) and created on or before it. Done = 1, counter habit = `value / effectiveTarget`, frozen day = 1. A weekly ("N times a week") habit is not owed on any day, but a completion counts as 1 due + 1 done on that day.
- Tasks: number of tasks completed that day; 1, 2, 3, 4+ map to levels 1–4.
- Cell level = max(habit level, task level). Habit level: up to 25% → 1, up to 50% → 2, up to 75% → 3, more → 4.
- Task completion day honors the "Day ends at" setting here (`taskCompletionDay(task, shiftMinutes: …)`). History, CSV export and the home widget still use the calendar day.

## Linux / NixOS packaging and modes

- `flake.nix` builds the app from source: `flutterSdk` (pinned tarball, patched ELF interpreter), `pubDeps` (fixed-output pub cache; the `_fetchedAt` timestamps inside `hosted/*/.cache` are removed for determinism), then the offline build. The flutter_tools app-jit snapshot does not run inside the nix sandbox, so `bin/flutter`/`bin/dart` are replaced by small `dart run` shims. SQLite is compiled from the official amalgamation (`sqliteAmalgamation`) through the `hooks.user_defines` section appended to `pubspec.yaml` at build time — the pub.dev `sqlite3` package would otherwise download binaries from GitHub.
- Runtime modes: `life-tracker` (normal), `--widget` (frameless compact window, handled in `linux/runner/my_application.cc`), `--status-json [path]` / `--status-svg [path]` (headless dump from `lib/widget/status_dump.dart`, invisible window).
- Data dir on Linux: `$XDG_DATA_HOME/com.prizrak.life_tracker/` (path_provider by GTK application ID).

## Known follow-ups

- History / CSV / home widget attribute task completions to the calendar day, unlike the Today activity map.
- The year heatmap (`history_page.dart`) and the Today activity map use slightly different level rules (the map counts frozen days as done and adds tasks).
