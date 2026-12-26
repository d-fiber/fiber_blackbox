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

import 'package:fiber_blackbox/gen/database/tables.g.dart';
import 'package:fiber_blackbox/src/common/change_feed.dart';
import 'package:fiber_blackbox/src/model/crash.dart';
import 'package:fiber_blackbox/src/model/crash_group.dart';
import 'package:fiber_blackbox/src/query/crash_order.dart';
import 'package:fiber_blackbox/src/query/crash_query.dart';
import 'package:fiber_blackbox/src/store/crash_filter.dart';
import 'package:fiber_blackbox/src/store/table/crash_row_crash.dart';
import 'package:meta/meta.dart';

/// The crashes a [CrashQuery] selects in the table `blackbox_crashes`,
/// given by `BlackboxStore.where`: nothing is read until one of its
/// operations is called.
///
/// [get] keeps the order and the limit of the query; [count], [groups] and
/// [delete] read its filters only.
///
/// ```dart
/// final fatal = store.where(const CrashQuery(isFatal: true));
/// final crashes = fatal.get();
/// final total = fatal.count();
/// fatal.delete();
/// ```
@internal
final class StoredCrashSelection {
  final BlackboxTables _tables;
  final ChangeFeed _feed;
  final CrashQuery _query;

  /// The crashes of `tables` that `query` selects, whose deletions are
  /// told to `feed`.
  const StoredCrashSelection({required this._tables, required this._feed, required this._query});

  /// The crashes, in the order of the query and up to its limit.
  List<Crash> get() {
    final filtered = _tables.crashes.where(crashFilter(_query));
    final ordered = switch (_query.order) {
      CrashOrder.latestFirst =>
        filtered.order(column: (o) => o.occurredAt, isDescending: true).order(column: (o) => o.id, isDescending: true),
      CrashOrder.oldestFirst => filtered.order(column: (o) => o.occurredAt).order(column: (o) => o.id),
    };
    final limit = _query.limit;
    return (limit == null ? ordered : ordered.limit(limit)).get().map((row) => row.crash).toList();
  }

  /// How many crashes are selected, whatever the limit.
  int count() => _tables.crashes.where(crashFilter(_query)).count();

  /// The selected crashes grouped by kind and type, whatever the order and
  /// the limit, the most frequent first.
  List<CrashGroup> groups() {
    final rows = _tables.crashes
        .where(crashFilter(_query))
        .select3(first: (o) => o.kind, second: (o) => o.type, third: (o) => o.occurredAt)
        .get();
    final fatalRows = _tables.crashes
        .where((o) => crashFilter(_query)(o)..isFatal.eq(true))
        .select2(first: (o) => o.kind, second: (o) => o.type)
        .get();
    final fatal = <String, int>{};
    for (final row in fatalRows) {
      final key = '${row.first.name}\u0000${row.second}';
      fatal[key] = (fatal[key] ?? 0) + 1;
    }
    final groups = <String, CrashGroup>{};
    for (final row in rows) {
      final key = '${row.first.name}\u0000${row.second}';
      final group = groups[key];
      groups[key] = CrashGroup(
        kind: row.first,
        type: row.second,
        crashes: (group?.crashes ?? 0) + 1,
        fatal: fatal[key] ?? 0,
        firstAt: group == null || row.third.isBefore(group.firstAt) ? row.third : group.firstAt,
        lastAt: group == null || row.third.isAfter(group.lastAt) ? row.third : group.lastAt,
      );
    }
    return groups.values.toList()..sort((a, b) => b.crashes.compareTo(a.crashes));
  }

  /// Deletes the selected crashes, whatever the order and the limit, and
  /// answers how many it deleted.
  int delete() {
    final deleted = _tables.crashes.where(crashFilter(_query)).delete().orThrow();
    if (deleted > 0) _feed.changed();
    return deleted;
  }
}
