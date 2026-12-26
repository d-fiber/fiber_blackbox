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

import 'package:fiber_blackbox/src/errors/blackbox_exception.dart';
import 'package:fiber_blackbox/src/model/crash.dart';
import 'package:fiber_blackbox/src/model/crash_id.dart';
import 'package:fiber_blackbox/src/read/blackbox_observable.dart';

/// The crash of one id, such as `Blackbox.instance.key(id)`, `null` when it
/// is not kept.
///
/// ```dart
/// final crash = Blackbox.instance.key(id).value;
/// Blackbox.instance.key(id).stream.listen(showCrash);
/// ```
///
/// Its failures are a [BlackboxException], as for every
/// [BlackboxObservable].
final class CrashAtKey extends BlackboxObservable<Crash?> {
  /// The id of the crash.
  final CrashId id;

  /// The crash [id].
  CrashAtKey(this.id) : super(read: (store) => store.key(id).get());
}
