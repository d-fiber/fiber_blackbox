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
import 'package:fiber_database/fiber_database.dart';

/// One crash, with the device as it was when it happened.
@Table(
  name: 'crashes',
  expiresAfter: Duration(days: 30),
  indexes: [
    Index(['kind', 'type', 'occurredAt']),
  ],
)
final class CrashRow {
  /// The id of the row, given when it was inserted.
  @PrimaryKey.rowId()
  final int id;

  /// When the crash happened.
  @Indexed()
  final DateTime occurredAt;

  /// Where it came from.
  final CrashKind kind;

  /// The type of what was thrown, or the name of the signal.
  final String type;

  /// What the error said, cut, empty when it could hold personal data.
  final String message;

  /// Where it was thrown, cut, `null` when unknown.
  final String? stack;

  /// Whether it ended the app.
  final bool isFatal;

  /// The platform it happened on.
  final CrashPlatform platform;

  /// The run of the timed call it went out of.
  final int? run;

  /// The number of that call in [run].
  final int? sequence;

  /// The contract of that call.
  final String? service;

  /// The method of that call.
  final String? method;

  /// The device when it happened.
  final DeviceSnapshot context;

  /// When the row was written, from which it expires after 30 days.
  @CreatedAt()
  final DateTime writtenAt;

  /// The row of one crash.
  const CrashRow({
    required this.id,
    required this.occurredAt,
    required this.kind,
    required this.type,
    required this.message,
    required this.isFatal,
    required this.platform,
    required this.context,
    required this.writtenAt,
    this.stack,
    this.run,
    this.sequence,
    this.service,
    this.method,
  });
}
