<h1 align="center">fiber_app_blackbox</h1>

<p align="center">
  <strong>The app side of the automatic capture of the crashes of a Flutter app: errors written by fiber_app, which can neither read nor delete them.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app_blackbox"><img src="https://img.shields.io/pub/v/fiber_app_blackbox.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_blackbox/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_blackbox/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_app_blackbox/score"><img src="https://img.shields.io/pub/points/fiber_app_blackbox" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_app_blackbox/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/app/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/app/CHANGELOG.md">Changelog</a> |
  <a href="https://github.com/d-fiber/fiber_blackbox">All the fiber_blackbox packages</a>
</p>

`fiber_app` uses it to keep the errors it catches itself. It only writes: the reads and the deletes belong to [fiber_services_blackbox](https://pub.dev/packages/fiber_services_blackbox). An error written before the services start the capture is kept in memory, up to a few, and written at the start.

## Installation

```sh
flutter pub add fiber_app_blackbox
```

## Quick start

```dart
BlackboxWriter.instance.record(error: error, stackTrace: stackTrace);
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_blackbox/blob/main/app/example/lib/main.dart) for a small screen built on it.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_blackbox/blob/main/LICENSE).
