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

import 'package:fiber_blackbox/fiber_blackbox.dart';

/// The errors `fiber_app` writes to the crashes of the app, with no way to
/// read or delete them.
///
/// ```dart
/// BlackboxWriter.instance.record(error: error, stackTrace: stackTrace);
/// ```
///
/// An error written before the services start the capture is kept in
/// memory, up to a few, and written at the start.
final class BlackboxWriter {
  /// The writer of the app.
  static final BlackboxWriter instance = BlackboxWriter();

  /// Keeps [error], thrown at [stackTrace] while Flutter built, laid out or
  /// painted, as a crash that did not end the app, and answers whether it
  /// was kept.
  bool record({required Object error, StackTrace? stackTrace}) =>
      BlackboxEngine.instance.record(error: error, stackTrace: stackTrace, kind: CrashKind.flutter, isFatal: false);
}
