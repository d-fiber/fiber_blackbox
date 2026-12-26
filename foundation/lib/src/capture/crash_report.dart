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

import 'package:fiber_blackbox/src/model/crash_kind.dart';
import 'package:fiber_blackbox/src/model/crash_platform.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// A crash before it is written: what the capture of an error, or the
/// crash file of the native side, gives the engine.
///
/// ```dart
/// final report = CrashReport.of(error: error, stackTrace: stackTrace, kind: CrashKind.dart, isFatal: false);
/// ```
@immutable
final class CrashReport with Parity {
  /// The most characters of a message kept.
  static const int maxMessage = 1000;

  /// The most characters of a stack kept.
  static const int maxStack = 32000;

  /// When it happened.
  final DateTime occurredAt;

  /// Where it came from.
  final CrashKind kind;

  /// The type of what was thrown, or the name of the signal.
  final String type;

  /// What the error said, at most [maxMessage] characters.
  final String message;

  /// Where it was thrown, at most [maxStack] characters.
  final String? stack;

  /// Whether it ended the app.
  final bool isFatal;

  /// The platform it happened on.
  final CrashPlatform platform;

  /// The timed call it went out of first.
  final FailedCall? call;

  /// The device when it happened.
  final DeviceSnapshot context;

  /// A crash of [kind] and [type], its [message] and [stack] cut to their
  /// most characters.
  CrashReport({
    required this.occurredAt,
    required this.kind,
    required this.type,
    required String message,
    required this.isFatal,
    required this.platform,
    required this.context,
    String? stack,
    this.call,
  }) : message = _cut(text: message, max: maxMessage),
       stack = stack == null ? null : _cut(text: stack, max: maxStack);

  /// The crash [error] thrown at [stackTrace] is, now, on this platform,
  /// with the timed call it went out of and the device of the moment.
  ///
  /// The message of an object that describes itself through its values,
  /// one with `Parity`, is left empty, as its values may be personal data.
  factory CrashReport.of({
    required Object error,
    required StackTrace? stackTrace,
    required CrashKind kind,
    required bool isFatal,
    required DateTime occurredAt,
  }) => CrashReport(
    occurredAt: occurredAt,
    kind: kind,
    type: error.runtimeType.toString(),
    message: error is Parity ? '' : _messageOf(error),
    stack: switch (stackTrace?.toString()) {
      final text? when text.isNotEmpty => text,
      _ => null,
    },
    isFatal: isFatal,
    platform: CrashPlatform.current,
    call: FailedCall.of(error),
    context: DeviceSnapshots.instance.current,
  );

  static String _messageOf(Object error) {
    try {
      return error.toString();
    } on Object catch (failure) {
      return 'The message could not be read: ${failure.runtimeType}.';
    }
  }

  /// [text] cut to [max] code units, one fewer when the cut would split a
  /// surrogate pair.
  static String _cut({required String text, required int max}) {
    if (text.length <= max) return text;
    return text.substring(0, _isHighSurrogate(text.codeUnitAt(max - 1)) ? max - 1 : max);
  }

  static bool _isHighSurrogate(int code) => code >= 0xd800 && code <= 0xdbff;

  @override
  void props(ParityProps props) => props
    ..value(name: 'occurredAt', value: occurredAt)
    ..value(name: 'kind', value: kind)
    ..value(name: 'type', value: type)
    ..value(name: 'message', value: message)
    ..value(name: 'stack', value: stack)
    ..value(name: 'isFatal', value: isFatal)
    ..value(name: 'platform', value: platform)
    ..value(name: 'call', value: call)
    ..value(name: 'context', value: context);
}
