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
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Unprintable {
  @override
  String toString() => throw StateError('no text');
}

void main() {
  test('two crashes, groups and queries of the same values are equal', () {
    // Arrange
    Crash crash(int id) => Crash(
      id: CrashId(id),
      occurredAt: DateTime.utc(2026, 12, 21),
      kind: CrashKind.signal,
      type: 'SIGSEGV',
      message: '',
      isFatal: true,
      platform: CrashPlatform.android,
      context: DeviceSnapshot.unknown,
      call: const ServiceCallId(run: 1, sequence: 2),
      service: 'CartService',
      method: 'load',
    );
    final group = CrashGroup(
      kind: CrashKind.dart,
      type: 'StateError',
      crashes: 2,
      fatal: 0,
      firstAt: DateTime.utc(2026),
      lastAt: DateTime.utc(2026, 2),
    );
    final two = int.parse('2');

    // Act
    final otherGroup = CrashGroup(
      kind: CrashKind.dart,
      type: 'StateError',
      crashes: two,
      fatal: 0,
      firstAt: DateTime.utc(2026),
      lastAt: DateTime.utc(2026, 2),
    );
    final query = CrashQuery(kinds: const [CrashKind.dart], limit: two);

    // Assert
    expect(crash(two), crash(2));
    expect(crash(1), isNot(crash(2)));
    expect(otherGroup, group);
    expect(query, const CrashQuery(kinds: [CrashKind.dart], limit: 2));
    expect(BlackboxOptions(maxCrashes: two), const BlackboxOptions(maxCrashes: 2));
  });

  test('a report cuts a long message and a long stack, and survives an error without text', () {
    // Arrange
    final long = 'x' * (CrashReport.maxStack + 10);

    // Act
    final report = CrashReport(
      occurredAt: DateTime.utc(2026),
      kind: CrashKind.isolate,
      type: 'RemoteError',
      message: long,
      stack: long,
      isFatal: false,
      platform: CrashPlatform.linux,
      context: DeviceSnapshot.unknown,
    );
    final unprintable = CrashReport.of(
      error: _Unprintable(),
      stackTrace: StackTrace.empty,
      kind: CrashKind.dart,
      isFatal: false,
      occurredAt: DateTime.utc(2026),
    );

    // Assert
    expect(report.message, hasLength(CrashReport.maxMessage));
    expect(report.stack, hasLength(CrashReport.maxStack));
    expect(report, isNot(unprintable));
    expect(unprintable.message, 'The message could not be read: StateError.');
    expect(unprintable.stack, isNull);
  });

  test('the platform is the one the app runs on', () {
    // Arrange
    final seen = <CrashPlatform>[];

    // Act
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      seen.add(CrashPlatform.current);
    }
    debugDefaultTargetPlatformOverride = null;

    // Assert
    expect(seen, [
      CrashPlatform.android,
      CrashPlatform.fuchsia,
      CrashPlatform.ios,
      CrashPlatform.linux,
      CrashPlatform.macos,
      CrashPlatform.windows,
    ]);
  });

  test('an exception names its code and its message', () {
    // Arrange
    const exception = BlackboxException(code: BlackboxErrorCode.unavailable, message: 'The disk is full.');

    // Act
    final text = exception.toString();

    // Assert
    expect(text, 'BlackboxException(unavailable): The disk is full.');
  });
}
