## 2.0.2

* Fixes `BlackboxEngine.record` for an error thrown again, such as a `const` error or a cached one: it is kept each time it is thrown from elsewhere, instead of once per launch. One throw that reaches two handlers, at the same stack trace, is still kept once.
* Fixes the cut of a long message or stack: it never ends on half of a character outside the Basic Multilingual Plane, such as an emoji, which was stored as U+FFFD.
* Requires `fiber_chrono` 2.0.2 or later, its latest version.

## 2.0.1

* Requires `fiber_chrono` 2.0.1, `fiber_log` 4.0.0 and `fiber_database` 2.0.1 or later, their latest versions. The crashes and their API are unchanged.

## 2.0.0

### Breaking changes

* `BlackboxOptions`, `CrashReport`, `CrashId`, `Crash`, `CrashGroup` and `CrashQuery` take the equality of `fiber_parity` 2.0.0, which differs from 1.x in three edge cases:
  * a map keyed by NaN compares its values: `{double.nan: 1}` no longer equals `{double.nan: 2}`;
  * a set or a map with an equality of its own, such as `Map.identity()` or a `SplayTreeSet` with a comparator, is compared by its contents, never by its own `contains`;
  * an `int` equals a `double` only when the `double` holds exactly that `int`.

  The fields of these classes are typed, and their only collections are the lists of `CrashQuery`, so the crashes and their queries compare as before. Code that does not rely on these edge cases has nothing to change.

### Dependencies

* Requires `fiber_database` 2.0.0, `fiber_chrono` 2.0.0 and `fiber_log` 3.4.0 or later, their latest versions: key rotations run one after the other, imports refuse values the tables cannot read back, and text matches handle lone surrogates and the NUL character. The crashes and their API are unchanged.
* Requires `fiber_parity` 2.0.0, `fiber_observable` 3.0.4 and `sqlite3` 3.9.4 or later, their latest versions.

## 1.0.2

* Fixes `BlackboxEngine.ingest`: a native crash line whose `time` is out of the range of a date is skipped instead of throwing a `RangeError` and losing the whole file.
* Fixes the rate of the crashes: a clock set back starts a new minute, instead of dropping every crash past `BlackboxOptions.maxPerMinute` until the clock catches up.
* Fixes two `BlackboxEngine.start` at once: the second waits for the first, instead of opening a second table and adding a second listener of uncaught errors that `stop` never removed.
* Fixes `BlackboxEngine.stop` asked while the start opens the table: the table is closed again and nothing is captured.

## 1.0.1

* `BlackboxEngine.start` deletes the crashes older than `BlackboxOptions.keepFor` (30 days at most) at each start, even when no crash is written then. Before, they were deleted only when a crash was written.
* Requires `fiber_database` 1.2.2, `fiber_log` 3.3.0 and `fiber_observable` 3.0.3 or later, their latest versions.

## 1.0.0

* Adds `BlackboxEngine`, which writes every error Logan sees uncaught (`CrashKind.flutter`, `CrashKind.dart`), the errors recorded by hand and the crashes of the native crash file (`ingest`) to the encrypted table `blackbox_crashes`, keeps them 30 days at most (`BlackboxOptions.keepFor`, shortened to 30 days with a warning when longer) and `BlackboxOptions.maxCrashes` at most, and `BlackboxOptions.maxPerMinute` per minute.
* Adds `Crash`, `CrashId`, `CrashKind`, `CrashPlatform` and `CrashReport`: each crash with the timed call it went out of and the `DeviceSnapshot` of the moment, its message cut and left empty for an object with `Parity`.
* Adds `CrashSelection` and `CrashQuery`, the reads and deletes of the crashes by time, kind, type, outcome, service call and device context, with their `count` and their `groups` (`CrashGroup`).
* Adds `parseNativeCrashes` and `nativeCrashContext`, the format of the native crash file.
* Adds `BlackboxException` and `BlackboxErrorCode`.
