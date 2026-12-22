## 1.0.1

* Requires `fiber_blackbox` 1.0.1, which deletes the crashes older than `keepFor` at each start, and `fiber_database` 1.2.2 or later, their latest versions.

## 1.0.0

* Adds `Blackbox`, the crashes of the app: `all`, `latest`, `between`, `after`, `before`, `ofKind`, `ofType`, `ofService`, `ofMethod`, `fatal`, `offline`, `where`, `byId`, each read with its `count`, `groups` and `delete`.
* Adds `Blackbox.record`, to keep an error a service caught, and `recordIsolate` and `ingest`, which `fiber_services` calls.
