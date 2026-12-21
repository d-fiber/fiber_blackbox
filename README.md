<h1 align="center">fiber_blackbox</h1>

<p align="center">
  <strong>Automatic crash capture for Flutter apps: Dart, Flutter, isolate and native crashes, each with the service call it came from and the device context of the moment, kept on the device for 30 days at most.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber_blackbox/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_blackbox/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber_blackbox/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

## Features

- **Nothing to write.** Every error nothing caught is kept: of Dart, of Flutter, of a background isolate, and the native crashes, read at the next launch.
- **The call and the device.** Each crash names the service call it went out of and keeps the network, the battery, the memory and the app version of that moment.
- **Read and clean up.** Between two dates, after or before a date, by kind, type or service call, the fatal ones, the offline ones; grouped by type; deletion of any of them.
- **30 days at most.** Older crashes are deleted on their own.

## Packages

| Package | Version | What it is |
|---|---|---|
| [`fiber_services_blackbox`](https://github.com/d-fiber/fiber_blackbox/tree/main/services) | [![pub package](https://img.shields.io/pub/v/fiber_services_blackbox.svg)](https://pub.dev/packages/fiber_services_blackbox) | The services side: `Blackbox`, its reads and deletes. |
| [`fiber_app_blackbox`](https://github.com/d-fiber/fiber_blackbox/tree/main/app) | [![pub package](https://img.shields.io/pub/v/fiber_app_blackbox.svg)](https://pub.dev/packages/fiber_app_blackbox) | The app side: the errors `fiber_app` writes. |
| [`fiber_blackbox`](https://github.com/d-fiber/fiber_blackbox/tree/main/foundation) | [![pub package](https://img.shields.io/pub/v/fiber_blackbox.svg)](https://pub.dev/packages/fiber_blackbox) | The table, the records and the capture both sides build on. |

## Documentation

The API reference of each package is on pub.dev: [services](https://pub.dev/documentation/fiber_services_blackbox/latest/), [app](https://pub.dev/documentation/fiber_app_blackbox/latest/), [foundation](https://pub.dev/documentation/fiber_blackbox/latest/).

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_blackbox/blob/main/LICENSE).
