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

import 'dart:convert';

import 'package:fiber_blackbox/src/capture/crash_report.dart';
import 'package:fiber_blackbox/src/model/crash_kind.dart';
import 'package:fiber_blackbox/src/model/crash_platform.dart';
import 'package:fiber_chrono/fiber_chrono.dart';

/// The crashes of the native crash file of [text], in the order they were
/// written.
///
/// The native side writes a crash to that file as the app dies, and the
/// next launch reads it. Each line is one crash, a JSON object:
///
/// ```json
/// {"kind":"signal","type":"SIGSEGV","time":1766300000000,"platform":"ios","context":{"batteryLevel":12}}
/// ```
///
/// `kind` is `nativeException` or `signal`, `time` the milliseconds since
/// the epoch, `context` what [nativeCrashContext] gave the native side last;
/// `message` and `stack` are there when the native side knows them. A
/// line cut by the death of the app, that is not a crash, or whose `time`
/// is not a date, is skipped.
List<CrashReport> parseNativeCrashes(String text) => [
  for (final line in const LineSplitter().convert(text))
    if (_reportOf(line) case final report?) report,
];

/// What the native side keeps to write with a crash: the device of
/// [snapshot] as a JSON object.
String nativeCrashContext(DeviceSnapshot snapshot) => jsonEncode(snapshot.toJson());

/// The most milliseconds from the epoch a `DateTime` holds.
const int _maxMilliseconds = 8640000000000000;

CrashReport? _reportOf(String line) {
  final Object? json;
  try {
    json = jsonDecode(line);
  } on FormatException {
    return null;
  }
  if (json is! Map<String, Object?>) return null;
  final kind = switch (json['kind']) {
    'signal' => CrashKind.signal,
    'nativeException' => CrashKind.nativeException,
    _ => null,
  };
  final type = json['type'];
  final time = json['time'];
  if (kind == null || type is! String || time is! int || time.abs() > _maxMilliseconds) return null;
  final context = json['context'];
  final message = json['message'];
  final stack = json['stack'];
  return CrashReport(
    occurredAt: DateTime.fromMillisecondsSinceEpoch(time, isUtc: true),
    kind: kind,
    type: type,
    message: message is String ? message : '',
    stack: stack is String ? stack : null,
    isFatal: true,
    platform: CrashPlatform.values.asNameMap()[json['platform']] ?? CrashPlatform.current,
    context: context is Map<String, Object?> ? DeviceSnapshot.fromJson(context) : DeviceSnapshot.unknown,
  );
}
