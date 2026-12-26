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

import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// How the crashes are kept.
///
/// ```dart
/// const BlackboxOptions(keepFor: Duration(days: 14), maxCrashes: 200);
/// ```
@immutable
final class BlackboxOptions with Parity {
  /// The longest time a crash is kept: 30 days. A longer [keepFor] keeps
  /// the crashes 30 days, and the start writes a warning to the logs.
  static const Duration maxKeepFor = Duration(days: 30);

  /// Whether the crashes are captured.
  final bool isEnabled;

  /// How long a crash is kept, at most [maxKeepFor].
  final Duration keepFor;

  /// How many crashes are kept at most, the oldest deleted first.
  final int maxCrashes;

  /// How many crashes are kept per minute at most, so that an error thrown
  /// on every frame does not fill the table.
  final int maxPerMinute;

  /// The options of the crashes, each with its default.
  const BlackboxOptions({
    this.isEnabled = true,
    this.keepFor = maxKeepFor,
    this.maxCrashes = 1000,
    this.maxPerMinute = 30,
  });

  /// [keepFor], at most [maxKeepFor].
  Duration get effectiveKeepFor => keepFor > maxKeepFor ? maxKeepFor : keepFor;

  @override
  void props(ParityProps props) => props
    ..value(name: 'isEnabled', value: isEnabled)
    ..value(name: 'keepFor', value: keepFor)
    ..value(name: 'maxCrashes', value: maxCrashes)
    ..value(name: 'maxPerMinute', value: maxPerMinute);
}
