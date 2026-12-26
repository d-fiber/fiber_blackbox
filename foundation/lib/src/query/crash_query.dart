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
import 'package:fiber_blackbox/src/query/crash_order.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// Which crashes a selection of `Blackbox` gives, and in which order.
///
/// Every filter left out matches every crash, and the filters given all
/// have to match. A list given empty matches no crash.
///
/// ```dart
/// final fatalOffline = Blackbox.instance.where(
///   CrashQuery(
///     from: DateTime.now().subtract(const Duration(days: 1)),
///     isFatal: true,
///     reachabilities: const [SnapshotReachability.offline],
///     limit: 20,
///   ),
/// );
/// ```
///
/// A time names an instant: a local [DateTime] and a UTC one of the same
/// instant select the same crashes.
@immutable
final class CrashQuery with Parity {
  /// The earliest crash, included, without limit when `null`.
  final DateTime? from;

  /// The time the crashes happened before, excluded, without limit when
  /// `null`.
  final DateTime? to;

  /// The kinds a crash is of one of, every kind when `null`.
  final List<CrashKind>? kinds;

  /// The types a crash is of one of, such as `StateError`, every type when
  /// `null`.
  final List<String>? types;

  /// Whether a crash ended the app: `true` for the fatal ones, `false` for
  /// the others, every crash when `null`.
  final bool? isFatal;

  /// The contracts of the call a crash went out of, every crash when
  /// `null`.
  final List<String>? services;

  /// The method of the call a crash went out of, every crash when `null`.
  final String? method;

  /// How far the internet answered when a crash happened, one of these,
  /// every crash when `null`.
  final List<SnapshotReachability>? reachabilities;

  /// Whether the battery saver was on, every crash when `null`.
  final bool? isPowerSaving;

  /// The highest charge of the battery, included, every crash when `null`.
  final int? maxBatteryLevel;

  /// Whether the app was in the foreground, every crash when `null`.
  final bool? isForeground;

  /// The order of the crashes.
  final CrashOrder order;

  /// The most crashes a read gives, 0 or more, all of them when `null`.
  ///
  /// `count`, `groups` and `delete` do not read it.
  final int? limit;

  /// A query of the crashes that match every filter given, in [order].
  const CrashQuery({
    this.from,
    this.to,
    this.kinds,
    this.types,
    this.isFatal,
    this.services,
    this.method,
    this.reachabilities,
    this.isPowerSaving,
    this.maxBatteryLevel,
    this.isForeground,
    this.order = CrashOrder.latestFirst,
    this.limit,
  });

  @override
  void props(ParityProps props) => props
    ..value(name: 'from', value: from)
    ..value(name: 'to', value: to)
    ..value(name: 'kinds', value: kinds)
    ..value(name: 'types', value: types)
    ..value(name: 'isFatal', value: isFatal)
    ..value(name: 'services', value: services)
    ..value(name: 'method', value: method)
    ..value(name: 'reachabilities', value: reachabilities)
    ..value(name: 'isPowerSaving', value: isPowerSaving)
    ..value(name: 'maxBatteryLevel', value: maxBatteryLevel)
    ..value(name: 'isForeground', value: isForeground)
    ..value(name: 'order', value: order)
    ..value(name: 'limit', value: limit);
}
