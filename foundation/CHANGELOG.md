## 3.0.0

### Breaking changes

The crash of one id is read through `CrashAtKey`, and the store under the reads names its crashes with a selector, then says what to do with them: `store.where(query).get()`, `store.key(id).get()`. Migration: replace each name as the table below says.

| Removed | Replacement |
|---|---|
| `CrashSelection.byId(id)` | `CrashAtKey(id)` |
| `BlackboxStore.select(query)` | `BlackboxStore.where(query).get()` |
| `BlackboxStore.count(query)` | `BlackboxStore.where(query).count()` |
| `BlackboxStore.groups(query)` | `BlackboxStore.where(query).groups()` |
| `BlackboxStore.delete(query)` | `BlackboxStore.where(query).delete()` |
| `BlackboxStore.byId(id)` | `BlackboxStore.key(id).get()` |
| `BlackboxStore.close()` | `BlackboxStore.dispose()` |
| `await BlackboxTables.open(database:, keys:)` | `final tables = BlackboxTables(); await tables.initialize(database:, keys:);` |
| `await BlackboxTables.inMemory(clock:)` | `final tables = BlackboxTables(); await tables.initialize(isInMemory: true, clock:);` |
| `BlackboxTables.close()` | `await BlackboxTables.dispose()` |

* `BlackboxEngine.start` takes the `DatabaseKeyStore` of `fiber_database` 3, whose `read()` and `write(key)` are now `get()` and `save(key)`.
* `BlackboxObservable` and `BlackboxEngine.isRecording` are the observables of `fiber_observable` 4.
* `BlackboxEngine.logTag` is the `LogTag` of `fiber_log` 5.
* `Crash.call` is the `ServiceCallId` of `fiber_chrono` 3.
* The `toString` of `BlackboxOptions`, `Crash`, `CrashGroup`, `CrashId`, `CrashQuery` and `CrashReport` escapes the texts it quotes, as `fiber_parity` 3.0.0 does: a backslash, a quote, a line break or a control character in a text no longer reads as another field. Texts without them print as before.
* A failed write, deletion or release of the table is written to the logs as a warning tagged `blackbox`, instead of to the console.

### Dependencies

* Requires `fiber_chrono` 3.0.0, `fiber_database` 3.1.0, `fiber_log` 5.0.0, `fiber_observable` 4.0.1 and `fiber_parity` 3.0.0, their latest versions. The table `blackbox_crashes` is unchanged: the crashes a device already keeps read back as they were written.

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
