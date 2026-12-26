<h1 align="center">fiber_services_blackbox</h1>

<p align="center">
  <strong>Automatic capture of the crashes of a Flutter app, Dart and native, read and deleted by time, kind, type, service call and device context.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_blackbox"><img src="https://img.shields.io/pub/v/fiber_services_blackbox.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_blackbox/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_blackbox/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_services_blackbox/score"><img src="https://img.shields.io/pub/points/fiber_services_blackbox" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_services_blackbox/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/services/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/services/CHANGELOG.md">Changelog</a> |
  <a href="https://github.com/d-fiber/fiber_blackbox">All the fiber_blackbox packages</a>
</p>

`fiber_services` starts the capture with the services: every error nothing caught, of Dart, of Flutter, of a background isolate, and the crashes the native side wrote as the app died, read at the next launch. This package gives the services `Blackbox`: the crashes between two dates, after or before a date, of a kind or a type, of a service call, the fatal ones, the offline ones, grouped by type, and their deletion. The crashes stay on the device, encrypted, 30 days at most.

## Installation

```sh
flutter pub add fiber_services_blackbox
```

## Quick start

```dart
final last = Blackbox.instance.latest(10).value;
Blackbox.instance.fatal.count.stream.listen(showFatalCount);
Blackbox.instance.before(DateTime.now().subtract(const Duration(days: 7))).delete();
Blackbox.instance.record(error: error, stackTrace: stackTrace);
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_blackbox/blob/main/services/example/lib/main.dart) for a small screen built on it.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_blackbox/blob/main/LICENSE).
