# Life Tracker

A personal tracker for habits, tasks, and goals. Runs on Linux (desktop) and Android (phone) from a single codebase. Data is stored on your device — no internet required.

| Today | Tasks & notes | History | Habits |
| --- | --- | --- | --- |
| ![Today](docs/screenshots/today-goals.jpg) | ![Tasks & notes](docs/screenshots/today-tasks-notes.jpg) | ![History](docs/screenshots/history.jpg) | ![Habits](docs/screenshots/habits.jpg) |


## Releases

Android APKs are built automatically by GitHub Actions and published on the
[Releases](https://github.com/yurei07/Life-Tracker/releases) page.

To cut a release:

```bash
# bump "version: 0.4.0+7" in pubspec.yaml, then:
git tag v0.4.0
git push origin v0.4.0
```

The workflow builds a release APK, runs the tests, and attaches
`life-tracker.apk` to the release. You can also trigger a build manually from
the **Actions** tab (**Release** → **Run workflow**).

## Features

- **Day check-in**: a 15-second daily modal (Today page, command palette or Ctrl+K) — mood, energy, sleep hours, key habits and a short note. One entry per logical day, synced like everything else.
- **Logical day**: "Day ends at" setting (00:00–05:00) — entries made at night before the configured time belong to the previous day. All screens compute "today" through a single helper.
- **Customizable home**: the Today page is built from widgets — day progress, things to do today, goals, habits, recent notes, the 12-week activity map, quick stats with a level, and a placeholder for a future relations graph. An edit mode (tune button) reorders blocks by drag or arrows and hides unneeded ones; the choice is saved on the device.
- **Desktop Bento home (≥ 960px)**: a Nothing-OS bento grid per the design mockup — one-row header (date + dot-matrix greeting, Ctrl+K search, LVL•XP badge, History, white check-in pill), left column with day progress (season pill), today's tasks with a highlighted Main Focus (MIT) and inline subtasks, habits with streaks and a Min/Norm/Max difficulty chip; right column with the compact relations graph, goal rows with an inline done checkmark, and a bottom row [12-week heatmap | notes]. Widget order applies within columns; phones keep the classic single column.
- **Desktop calendar split-view (≥ 960px)**: the month grid with a task/event legend on the left, the selected day's agenda (tasks with checkboxes, events, search and importance filters) on the right with its own «New event» button; phones keep the single-column layout with the floating button.
- **Habit difficulty**: counters can define Min / Norm / Max thresholds; the active level switches from the home tile chip or the habit form and drives completion, day progress and the activity map. Old data keeps working (empty thresholds equal the normal target).
- **Day progress**: a single percentage ring and bar on the Today page combine tasks and habits; the breakdown pills show "Tasks 3/5 · Habits 2/3". Habits can be excluded (Settings → Day and progress), the Today list length is the configurable "day focus limit", and an empty day shows 0% instead of breaking.
- **Activity map (Today)**: a 12-week grid colored by the share of the day's habit plan done and the number of completed tasks. An (i) button next to the title explains exactly what counts.
- **Subtasks on the home screen**: tasks with subtasks show "X/Y done · %" right in the list; the compact list expands with checkboxes so subtasks can be ticked off without opening the task.
- **Goals**: progress, units, deadline, color, icon, block plan with milestone checkboxes, linked tasks listed right on the goal card, and an Archive filter — completed goals move out of the active list. The card has a quick done checkmark, milestones can be ticked right in the list, and the goal page shows them as a vertical timeline with dates, statuses and quick checkboxes.
- **Flexible reminders (Android)**: per task and per event reminders at the exact time or N minutes before (5/15/30/60 or your own), repeating once/daily/weekdays/weekends/specific days/custom interval. Quick on/off toggle in the card menu; everything is rescheduled automatically when a task changes; morning/evening check-in reminders; quiet hours ("Do not disturb") shift notifications to their end. Android 13+ POST_NOTIFICATIONS is requested on start (with a status row and a link to system settings), and exact alarms are used when the special permission is granted. A test-notification button verifies the whole chain.
- **Habits**: yes/no checkmarks and counters, schedules by weekday or N times a week, streaks, configurable freezes per week (grace days, retroactive via long-press on the calendar), description, block notes, and checklist subtasks.
- **Tasks**: due date and time, importance, tags, color, pinning, description, subtasks with progress, goal linking, search, and a "move unfinished to today" action in the app bar.
- **Notes**: a fast editor — one clean writing area with a compact top toolbar (checkbox list, heading, list, tag, link to a goal/task for the future relations graph). Interactive checkboxes live right in the note. Tags, icons, photos, `[[...]]` wiki links with backlinks, pin, search and one-tap conversion into a task are all still there.
- **Calendar**: events with importance and color, tasks per day, filter by importance.
- **Relations graph (Nothing OS style)**: an interactive graph linking goals, tasks, habits, notes and tags — edges come from goal/task/note bindings, shared tags and [[...]] mentions. Deep black canvas with a dot matrix, glowing monochrome nodes sized by their link count, red Nothing accents (#D71920) for active goals and main hubs, pinch zoom, pan and tap-to-open. Available as a compact home widget with an expand button and as a full screen from the command palette.
- **Progression (gamification)**: XP for tasks, subtasks, habits and goals; levels with an XP bar, achievements and XP history. Missed must-do habits and overdue tasks cost a little XP or spend a "discipline shield" (1 per 7 rhythm days, saves from a penalty automatically); total XP never drops below zero. Seasons run in 4-week cycles with an automatic recovery week (no penalties, lower norm), plus a "Rest day / Sick" button that freezes penalties without losing progress. Coming back after 3+ idle days grants ×2 XP for the day. Stored locally per device.
- **History**: day summaries, 14-day chart, **year activity heatmap** (GitHub-style, tap a cell to inspect the day), **weekly review** (percent, best day, delta vs last week) and **local insights** — simple correlations between sleep/habits and mood/energy (shown only when there is enough check-in data).
- **Navigation**: a floating capsule bar on the phone (blur, soft shadow, pill-shaped active state) and a side rail on desktop.
- **Quick input**: Ctrl+K / Cmd+K opens a command palette from anywhere — day check-in, new task/habit/note, jump to any tab. Also a bolt button next to the search field and in the side rail.
- **Settings**: grouped into Day and progress / Notifications / Appearance / Sync / Data and backup / About, with compact-card mode, theme, palettes, fonts and JSON + CSV export/import. There is deliberately no "reset all data" button.
- **Backup**: full JSON export/import (Settings → Data) merging last-write-wins, plus a **CSV day summary** export. The JSON import validates structure and never overwrites newer local edits.
- **Sync**: desktop ↔ phone sync with last-write-wins conflict resolution.
- **Reminders**: events and tasks support MULTIPLE reminders each (e.g., 1 day, 1 hour, 15 minutes before, at the time, or an exact time) with an add/remove list right in the editor; Android notifications replan automatically. Repeating reminders (daily/weekdays/custom days/interval) still apply per record.

## Install on NixOS / Linux

The repo ships a `flake.nix` that builds a self-contained Linux package with the pinned Flutter SDK (the same 3.50.1 as CI), patched ELF binaries, a wrapped GTK runtime and an application menu entry.

```bash
# One-off run:
nix run github:yurei07/Life-Tracker

# Declarative install:
nix profile install github:yurei07/Life-Tracker

# From a checkout:
nix build .#default
```

home-manager / configuration.nix usage:

```nix
inputs.life-tracker.url = "github:yurei07/Life-Tracker";
# ...
home.packages = [ inputs.life-tracker.packages.x86_64-linux.default ];
```

- Binary: `life-tracker`; data lives in the standard XDG dir: `~/.local/share/com.prizrak.life_tracker/` (respects `$XDG_DATA_HOME`).
- Menu entry `Life Tracker` (`.desktop` + icon) appears in rofi/wofi/GNOME/KDE after install.
- Sync with the phone: use the built-in sync server (Settings → Sync) or export/import a JSON backup (Settings → Data) via any cloud folder.

### Desktop widget (Nothing OS style)

```bash
life-tracker --widget          # small frameless window: day progress + level + relations graph
```

Pin it on Hyprland:

```ini
# exec-once a widget pinned to a specific workspace/monitor
exec-once = [workspace special:widget silent] life-tracker --widget
windowrulev2 = float,class:^(com.prizrak.life_tracker)$
windowrulev2 = pin,class:^(com.prizrak.life_tracker)$,title:^life_tracker$   # widget window
bind = $mainMod SHIFT, G, exec, life-tracker --widget
```

Sway:

```
for_window [app_id="com.prizrak.life_tracker" title="life_tracker"] floating enable, sticky enable
```

(On GNOME/KDE just bind a hotkey to `life-tracker --widget` in the keyboard settings.)

### Status for Waybar / Eww / Quickshell

Headless dumps of the current status:

```bash
life-tracker --status-json                 # ~/.cache/life-tracker/status.json
life-tracker --status-svg                  # Nothing-OS style SVG ring
life-tracker --status-json /tmp/status.json
```

JSON fields: `day.percent`, `day.tasksDone/Total`, `day.habitsDone/Total`, `level`, `xp`, `xpIntoLevel`, `xpForLevel`, `shields`, `rhythm`, `seasonWeek`, `recoveryWeek`, `restToday`, `graph.nodes/edges`.

Waybar module example:

```jsonc
"custom/life": {
  "exec": "life-tracker --status-json && cat ~/.cache/life-tracker/status.json",
  "interval": 300,
  "format": "{} LVL",
  "return-type": "json"
}
```

The app window stays invisible during a dump and exits immediately.

## Getting started

```bash
flutter pub get
dart run build_runner build                                # generate database code
flutter gen-l10n                                           # translations (usually runs automatically)
flutter run -d linux                                       # desktop
flutter run                                                # phone over USB (debugging enabled)
flutter test
```

## Project structure

```
lib/
  core/            dates, settings, localization access
  data/database/   tables and database (Drift / SQLite)
  features/
    habits/        habits: streak logic, repository, screens
    tasks/         tasks with due dates
    notes/         notes and photos
    media/         photo upload to the server
    sync/          sync and server settings
    today/         home page
    settings/      settings
  home/            navigation (bottom bar on phone, side rail on desktop)
  l10n/            translations (app_ru.arb, app_en.arb)
  shared/          shared widgets
test/              tests for logic, repositories, and screens
server/            sync server (stdlib-only Python)
.github/           CI and release workflows
AGENTS.md          project map, commands and rules for AI coding sessions
```

## Design rules worth remembering

- Days are stored as strings like `2026-10-26`, not as points in time, so streaks don't break because of time zones. "Today" is always computed via `logicalDayOf` / `todayProvider`, which honor the "day ends at" setting.
- Records are never deleted physically; they are marked with `deletedAt`. This is required for sync, which carries the deletion to other devices.
- Reminder rules live in `lib/core/notifications/reminder_rules.dart` as pure functions (offsets, repeats, quiet hours) — covered by unit tests; the scheduler (`reminder_scheduler.dart`) replans everything on every data change and app start.
- Freezing keeps a streak alive and is configurable (1–3 per week, Settings). It works retroactively: long-press a day in the habit calendar to mark a past day done, set a counter value or freeze it.
- Conflicts are resolved by modification time in milliseconds (last-write-wins). If a device's clock is far off, its edits will win.

## Keyboard shortcut

Ctrl+K (Cmd+K on macOS) opens the command palette from any screen.

## Sync

Data syncs through a server on a home server, accessed via Tailscale. The server is `server/sync_server.py`, using only the Python standard library. Server data lives in `/home/server/life-tracker-data/sync.sqlite`.

- Note photos are stored as separate files in `/home/server/life-tracker-data/media`. The database keeps only a `photoId` per note; the image is fetched from the server via `GET /api/media/<id>`. Upload is `POST /api/media/<id>` with `Content-Type: image/jpeg|png|webp|gif`, deletion is `DELETE /api/media/<id>`, all under the same token.

- Address: `http://100.91.133.84:8787` (Tailscale) or `http://192.168.0.4:8787` (home network). Configured in the app.
- The token lives on the server in `/home/server/life-tracker-data/token`. Enter it in the app: Settings → Sync. The token is never committed to the repository.
- Phone: the APK is available at `http://100.91.133.84:8787/downloads/life-tracker.apk`, or from the GitHub Releases page. Tailscale is needed on the phone for sync.
- Test against a real server: `LT_SYNC_URL=http://100.91.133.84:8787 LT_SYNC_TOKEN=... flutter test test/sync_e2e_test.dart`.

Updating the server: copy `server/sync_server.py` and `server/life-tracker-sync.service` to `~/life-tracker-sync/` on the server, then `sudo install` for the unit file and `sudo systemctl restart life-tracker-sync`. Day check-ins sync through the `day_entries` table — after updating the app, redeploy the server file so the new table is accepted.

Backups: copy `server/backup.sh` to `~/life-tracker-sync/` too, then

```bash
sudo install -o root -g root -m 644 life-tracker-backup.service life-tracker-backup.timer /etc/systemd/system/
sudo systemctl enable --now life-tracker-backup.timer
```

The timer runs `backup.sh` every 3 hours into `/home/server/life-tracker-backups/` (daily rotation, 31 days kept).

Note: without a signing key the release APK falls back to the debug signature from the Flutter template. Set up your own key as described below.

## APK signing

Release builds automatically use your own key if `android/key.properties` exists, otherwise they fall back to the debug key. Create a keystore once (keep it safe — it can never be recreated):

```bash
keytool -genkey -v -keystore ~/keys/life-tracker-upload-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (already gitignored) from `android/key.properties.example`:

```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=/home/you/keys/life-tracker-upload-key.jks
```

For signed releases from GitHub Actions, add repository secrets (Settings → Secrets and variables → Actions):
- `KEYSTORE_BASE64` — base64 of the `.jks` file: `base64 -w0 ~/keys/life-tracker-upload-key.jks`
- `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS`

If the secrets are absent, the workflow still builds with the debug signature.
