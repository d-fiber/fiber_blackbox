// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

/// The table, the records and the capture of the crashes of a Flutter app.
///
/// An app does not import it: `fiber_services` captures every crash on its
/// own and gives the reads through `Blackbox`, and `fiber_app` writes the
/// errors it catches through `fiber_app_blackbox`. Both build on this
/// package, which holds what they share:
///
/// - `BlackboxEngine`, which writes every error Logan sees uncaught, and the
///   crashes the native side wrote as the app died, to the encrypted table
///   `blackbox_crashes`, and keeps them 30 days at most.
/// - `Crash`, one crash, with the service call it went out of and the
///   `DeviceSnapshot` of the moment.
/// - `CrashSelection`, the reads and deletes of the crashes by time, kind,
///   type, service call and device context.
///
/// ```dart
/// await BlackboxEngine.instance.start();
/// BlackboxEngine.instance.record(error: error, stackTrace: stackTrace, kind: CrashKind.dart, isFatal: false);
/// final crashes = CrashSelection(const CrashQuery(limit: 10)).value;
/// ```
library;

export 'package:fiber_blackbox/src/blackbox_engine.dart';
export 'package:fiber_blackbox/src/blackbox_options.dart';
export 'package:fiber_blackbox/src/capture/crash_report.dart';
export 'package:fiber_blackbox/src/errors/blackbox_error_code.dart';
export 'package:fiber_blackbox/src/errors/blackbox_exception.dart';
export 'package:fiber_blackbox/src/model/crash.dart';
export 'package:fiber_blackbox/src/model/crash_group.dart';
export 'package:fiber_blackbox/src/model/crash_id.dart';
export 'package:fiber_blackbox/src/model/crash_kind.dart';
export 'package:fiber_blackbox/src/model/crash_platform.dart';
export 'package:fiber_blackbox/src/native/native_crashes.dart';
export 'package:fiber_blackbox/src/query/crash_order.dart';
export 'package:fiber_blackbox/src/query/crash_query.dart';
export 'package:fiber_blackbox/src/read/blackbox_observable.dart';
export 'package:fiber_blackbox/src/read/crash_at_key.dart';
export 'package:fiber_blackbox/src/read/crash_selection.dart';
export 'package:fiber_blackbox/src/store/blackbox_slot.dart';
