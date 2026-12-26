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

import 'package:fiber_blackbox/src/model/crash.dart';
import 'package:fiber_blackbox/src/model/crash_id.dart';
import 'package:fiber_blackbox/src/store/table/crash_row.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:meta/meta.dart';

/// The [Crash] a row of the table `blackbox_crashes` holds.
///
/// ```dart
/// final crash = row.crash;
/// ```
@internal
extension CrashRowCrashExtension on CrashRow {
  /// The crash of the row, with the call it went out of when both its run
  /// and its sequence are kept.
  Crash get crash {
    final run = this.run;
    final sequence = this.sequence;
    return Crash(
      id: CrashId(id),
      occurredAt: occurredAt,
      kind: kind,
      type: type,
      message: message,
      stack: stack,
      isFatal: isFatal,
      platform: platform,
      call: run != null && sequence != null ? ServiceCallId(run: run, sequence: sequence) : null,
      service: service,
      method: method,
      context: context,
    );
  }
}
