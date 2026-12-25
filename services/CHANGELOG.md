## 2.0.1

* Requires `fiber_blackbox` 2.0.2 and `fiber_chrono` 2.0.2 or later, their latest versions: a `const` error thrown again is kept, a cut never ends on half a character, and the slow-call warnings come back after a clock set back. The API is unchanged.

## 2.0.0

### Breaking changes

* The classes re-exported from `fiber_blackbox` 2.0.1 and `fiber_chrono` 2.0.1, `BlackboxOptions`, `Crash`, `CrashGroup`, `CrashId`, `CrashQuery`, `DeviceSnapshot` and `ServiceCallId`, take the equality of `fiber_parity` 2.0.0, which differs from 1.x in three edge cases:
  * a map keyed by NaN compares its values;
  * a set or a map with an equality of its own, such as `Map.identity()`, is compared by its contents;
  * an `int` equals a `double` only when the `double` holds exactly that `int`.

  The fields of these classes are typed, so only a collection built by the caller with an equality of its own can compare differently.

### Dependencies

* Requires `fiber_blackbox` 2.0.1, `fiber_chrono` 2.0.1, `fiber_database` 2.0.1 and `sqlite3` 3.9.4 or later, their latest versions. The API of this package itself is unchanged.

## 1.0.1

* Requires `fiber_blackbox` 1.0.1, which deletes the crashes older than `keepFor` at each start, and `fiber_database` 1.2.2 or later, their latest versions.

## 1.0.0

* Adds `Blackbox`, the crashes of the app: `all`, `latest`, `between`, `after`, `before`, `ofKind`, `ofType`, `ofService`, `ofMethod`, `fatal`, `offline`, `where`, `byId`, each read with its `count`, `groups` and `delete`.
* Adds `Blackbox.record`, to keep an error a service caught, and `recordIsolate` and `ingest`, which `fiber_services` calls.
