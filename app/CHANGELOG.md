## 2.0.0

### Breaking changes

* `BlackboxWriter.record` takes its error by name, as every function of two parameters or more does: write `BlackboxWriter.instance.record(error: error, stackTrace: stackTrace)`.

| Removed | Replacement |
|---|---|
| `BlackboxWriter.instance.record(error, stackTrace:)` | `BlackboxWriter.instance.record(error: error, stackTrace:)` |

### Dependencies

* Requires `fiber_blackbox` 3.0.0 or later, its latest version, and tests with `fiber_database` 3.1.0.

## 1.0.3

* Requires `fiber_blackbox` 2.0.2 or later, its latest version. The API is unchanged.

## 1.0.2

* Requires `fiber_blackbox` 2.0.1 or later, its latest version, and tests with `fiber_database` 2.0.1. The API is unchanged.

## 1.0.1

* Requires `fiber_blackbox` 1.0.1 and `fiber_database` 1.2.2 or later, their latest versions.

## 1.0.0

* Adds `BlackboxWriter`, which writes the errors `fiber_app` catches and can neither read nor delete them.
