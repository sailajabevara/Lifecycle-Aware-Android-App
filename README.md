# Lifecycle Master

An advanced Flutter/Android application demonstrating production-grade
patterns for **app lifecycle management**, **state persistence across
process death**, **foreground services**, and **background task
scheduling with WorkManager**.

## Features

- **Lifecycle Dashboard** — live view of the current `AppLifecycleState`,
  configuration-change count, and an event timeline.
- **SQLite-backed state persistence** (`app_state` table) so form values
  and scroll positions survive process death.
- **Foreground service** (`LifecycleMasterForegroundService`) tracking
  cumulative uptime in `SharedPreferences` (`service_total_uptime_seconds`).
- **Three WorkManager background tasks**: `syncDataTask` (15 min),
  `cleanupTask` (daily), `healthCheckTask` (30 min) — all logged to
  `app_data/worker_executions.json`.
- **Configuration change handling** (orientation, theme, locale, font
  scale) logged to `app_data/config_changes.json`.
- **Exact alarm scheduling** via native `AlarmManager`, logged to
  `app_data/scheduled_alarms.json`.
- **Periodic state snapshots** (`app_data/state_snapshot.json`) with
  restoration on cold start after process death.
- **Plain-text lifecycle event log** at `app_data/lifecycle_events.log`
  (format: `[ISO8601] [event_type] [json_metadata]`).
- **Integration tests** covering dashboard rendering, form-state
  retention across a simulated rotation, and service/alarm controls.

## Project Structure

```
lib/
  managers/
    lifecycle_manager.dart        # WidgetsBindingObserver-based lifecycle tracking
    state_recovery_manager.dart   # Periodic snapshots + restoreFromSnapshot()
  services/
    foreground_service.dart       # Dart controller for the native foreground service
    alarm_service.dart            # Exact alarm scheduling + logging
  database/
    state_database.dart           # sqflite app_state table (CRUD)
  workers/
    background_workers.dart       # WorkManager callbackDispatcher + 3 tasks
  utils/
    configuration_handler.dart    # Orientation/theme/locale/fontScale detection
    file_logger.dart              # Shared JSON/log file read-append-write helpers
    constants.dart                # All file names, keys, channel IDs in one place
  main.dart                       # Dashboard UI + app entry point

android/
  app/src/main/kotlin/.../
    MainActivity.kt                     # Platform channel handlers
    LifecycleMasterForegroundService.kt # Native foreground service
    ExactAlarmReceiver.kt               # BroadcastReceiver for exact alarms

integration_test/
  lifecycle_test.dart             # Integration tests

app_data/                          # Runtime-generated logs & snapshots (gitignored)
```

## Prerequisites

- Flutter SDK 3.22+ (stable channel) — https://docs.flutter.dev/get-started/install
- Android SDK (API 34) with a device or emulator running **API 23+**
- A JDK 17 (bundled with recent Android Studio installs)

## Setup

```bash
flutter pub get
cp android/local.properties.example android/local.properties
# edit android/local.properties to point at your sdk.dir and flutter.sdk
```

## Running the app

```bash
flutter run
```

## Building the release APK

```bash
flutter build apk --release
```

This produces the artifact at the path required by this task:

```
build/app/outputs/flutter-apk/app-release.apk
```

> **Note on this submission:** the APK itself is a compiled binary that
> must be produced by the Flutter/Android toolchain (`flutter build apk`)
> on a machine with the Android SDK installed. It is not source code and
> cannot be generated without that toolchain — run the command above
> locally or in CI to produce it before final submission.

## Running static analysis in Docker (required for Difficulty 4)

```bash
docker-compose up analyzer
```

This builds a container with the Flutter SDK, runs `flutter pub get`,
then `flutter analyze`, and exits with status `0` if analysis passes.

## Running integration tests

With a device/emulator attached:

```bash
flutter test integration_test/lifecycle_test.dart
```

## Simulating process death (manual verification)

```bash
adb shell am kill com.example.lifecycle_master
```

Then reopen the app from the recent-apps list and confirm the dashboard's
persisted text field and event timeline reflect the previously saved
state (restored via `StateRecoveryManager.restoreFromSnapshot()`).

## Verifying background work

- **WorkManager tasks**: check `app_data/worker_executions.json` after
  the app has run for a while (Android may batch/delay periodic work;
  you can force-run a task via `adb shell cmd jobscheduler run -f
  com.example.lifecycle_master <job_id>` for faster verification).
- **Exact alarms**: `adb shell dumpsys alarm | grep lifecycle_master`
- **Config changes**: rotate the emulator (`Ctrl+F11` / `Ctrl+F12` on
  most emulators) and check `app_data/config_changes.json`.

## Environment variables

See [`.env.example`](.env.example). This project has no required
environment variables for its core functionality; the file is included
per the submission requirements as a template for future configuration.

## Permissions

Declared in `android/app/src/main/AndroidManifest.xml`:
`FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `POST_NOTIFICATIONS`,
`SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`,
`INTERNET`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`. On Android 13+, request
`POST_NOTIFICATIONS` at runtime before starting the foreground service.

## Architecture notes

- State management uses `provider` (`ChangeNotifier`) for the lifecycle
  dashboard's reactive UI, kept deliberately lightweight so lifecycle and
  background-isolate code (which cannot easily share widget-tree state)
  stays decoupled via the SQLite/file-based persistence layer instead.
- All JSON log files share a single read-modify-write helper
  (`FileLogger`) to keep the append logic and schema consistent across
  `worker_executions.json`, `config_changes.json`, and
  `scheduled_alarms.json`.
- Native Android integration (foreground service, exact alarms) is
  isolated behind two `MethodChannel`s so the Dart codebase stays
  portable and the platform-specific code is easy to audit in one place.
