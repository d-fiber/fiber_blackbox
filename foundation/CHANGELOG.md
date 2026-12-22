## 1.0.1

* `BlackboxEngine.start` deletes the crashes older than `BlackboxOptions.keepFor` (30 days at most) at each start, even when no crash is written then. Before, they were deleted only when a crash was written.
* Requires `fiber_database` 1.2.2, `fiber_log` 3.3.0 and `fiber_observable` 3.0.3 or later, their latest versions.

## 1.0.0

* Adds `BlackboxEngine`, which writes every error Logan sees uncaught (`CrashKind.flutter`, `CrashKind.dart`), the errors recorded by hand and the crashes of the native crash file (`ingest`) to the encrypted table `blackbox_crashes`, keeps them 30 days at most (`BlackboxOptions.keepFor`, shortened to 30 days with a warning when longer) and `BlackboxOptions.maxCrashes` at most, and `BlackboxOptions.maxPerMinute` per minute.
* Adds `Crash`, `CrashId`, `CrashKind`, `CrashPlatform` and `CrashReport`: each crash with the timed call it went out of and the `DeviceSnapshot` of the moment, its message cut and left empty for an object with `Parity`.
* Adds `CrashSelection` and `CrashQuery`, the reads and deletes of the crashes by time, kind, type, outcome, service call and device context, with their `count` and their `groups` (`CrashGroup`).
* Adds `parseNativeCrashes` and `nativeCrashContext`, the format of the native crash file.
* Adds `BlackboxException` and `BlackboxErrorCode`.
