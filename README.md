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

- **Habits**: yes/no checkmarks and counters, schedules by weekday or N times a week, streaks, one freeze per week, 12-week calendar heatmap, description, block notes, and checklist subtasks.
- **Tasks**: due date and time, importance, tags, color, pinning, description, and subtasks with progress.
- **Notes**: block editor (headings, lists, checkboxes), tags, icons, photos, `[[...]]` wiki links with backlinks, search.
- **Goals**: progress, units, deadline, color, icon, block plan with a decomposition template.
- **Calendar**: events with importance and color, tasks per day, filter by importance.
- **Settings**: dark/light theme, palettes, saved custom palettes, bundled fonts, Russian and English.
- **Backup**: full JSON export/import (Settings → Data). The file uses the same record format as sync, so importing merges data last-write-wins and never overwrites newer local edits.
- **Sync**: desktop ↔ phone sync with last-write-wins conflict resolution.
- **Reminders**: notifications on Android.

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
```

## Design rules worth remembering

- Days are stored as strings like `2026-10-26`, not as points in time, so streaks don't break because of time zones.
- Records are never deleted physically; they are marked with `deletedAt`. This is required for future sync.
- Freezing is available once a week and keeps a streak alive. It works retroactively: long-press a day in the habit calendar to mark a past day done, set a counter value or freeze it (the domain logic allows freezing any not-yet-done day of the current week).
- Conflicts are resolved by modification time in milliseconds (last-write-wins). If a device's clock is far off, its edits will win.

## Sync

Data syncs through a server on a home server, accessed via Tailscale. The server is `server/sync_server.py`, using only the Python standard library. Server data lives in `/home/server/life-tracker-data/sync.sqlite`.

- Note photos are stored as separate files in `/home/server/life-tracker-data/media`. The database keeps only a `photoId` per note; the image is fetched from the server via `GET /api/media/<id>`. Upload is `POST /api/media/<id>` with `Content-Type: image/jpeg|png|webp|gif`, deletion is `DELETE /api/media/<id>`, all under the same token.

- Address: `http://100.91.133.84:8787` (Tailscale) or `http://192.168.0.4:8787` (home network). Configured in the app.
- The token lives on the server in `/home/server/life-tracker-data/token`. Enter it in the app: Settings → Sync. The token is never committed to the repository.
- Phone: the APK is available at `http://100.91.133.84:8787/downloads/life-tracker.apk`, or from the GitHub Releases page. Tailscale is needed on the phone for sync.
- Test against a real server: `LT_SYNC_URL=http://100.91.133.84:8787 LT_SYNC_TOKEN=... flutter test test/sync_e2e_test.dart`.

Updating the server: copy `server/sync_server.py` and `server/life-tracker-sync.service` to `~/life-tracker-sync/` on the server, then `sudo install` for the unit file and `sudo systemctl restart life-tracker-sync`.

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
