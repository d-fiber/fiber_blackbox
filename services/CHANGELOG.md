## 1.0.0

* Adds `Blackbox`, the crashes of the app: `all`, `latest`, `between`, `after`, `before`, `ofKind`, `ofType`, `ofService`, `ofMethod`, `fatal`, `offline`, `where`, `byId`, each read with its `count`, `groups` and `delete`.
* Adds `Blackbox.record`, to keep an error a service caught, and `recordIsolate` and `ingest`, which `fiber_services` calls.
