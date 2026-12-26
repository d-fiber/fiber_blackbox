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

import 'package:fiber_blackbox/src/model/crash_id.dart';
import 'package:fiber_blackbox/src/model/crash_kind.dart';
import 'package:fiber_blackbox/src/model/crash_platform.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// One crash: what was thrown, where, the service call it went out of, and
/// the device at that moment.
///
/// ```dart
/// final crash = Blackbox.instance.latest(1).value.single;
/// print('${crash.type} in ${crash.service}.${crash.method}');
/// ```
///
/// Nothing of an object that describes itself through its values, such as
/// a model with `Parity`, is kept: its [message] is empty, as its values may
/// be personal data.
@immutable
final class Crash with Parity {
  /// Which crash it is.
  final CrashId id;

  /// When it happened.
  final DateTime occurredAt;

  /// Where it came from.
  final CrashKind kind;

  /// The type of what was thrown, such as `StateError`, or the name of the
  /// signal, such as `SIGSEGV`.
  final String type;

  /// What the error said, cut to 1000 characters, empty when it could hold
  /// personal data.
  final String message;

  /// Where it was thrown, cut to 32 000 characters, `null` when unknown.
  final String? stack;

  /// Whether it ended the app.
  final bool isFatal;

  /// The platform it happened on.
  final CrashPlatform platform;

  /// The timed call it went out of first, `null` when it went out of none.
  /// `Chrono.instance.key` reads it while it is kept.
  final ServiceCallId? call;

  /// The contract of [call], such as `CartService`.
  final String? service;

  /// The method of [call], such as `checkout`.
  final String? method;

  /// The device when it happened.
  final DeviceSnapshot context;

  /// The crash [id] of [kind], of [type].
  const Crash({
    required this.id,
    required this.occurredAt,
    required this.kind,
    required this.type,
    required this.message,
    required this.isFatal,
    required this.platform,
    required this.context,
    this.stack,
    this.call,
    this.service,
    this.method,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'id', value: id)
    ..value(name: 'occurredAt', value: occurredAt)
    ..value(name: 'kind', value: kind)
    ..value(name: 'type', value: type)
    ..value(name: 'message', value: message)
    ..value(name: 'stack', value: stack)
    ..value(name: 'isFatal', value: isFatal)
    ..value(name: 'platform', value: platform)
    ..value(name: 'call', value: call)
    ..value(name: 'service', value: service)
    ..value(name: 'method', value: method)
    ..value(name: 'context', value: context);
}
