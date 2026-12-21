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
import 'package:fiber_blackbox/src/capture/crash_report.dart';
import 'package:fiber_blackbox/src/common/change_feed.dart';
import 'package:fiber_blackbox/src/model/crash.dart';
import 'package:fiber_blackbox/src/model/crash_group.dart';
import 'package:fiber_blackbox/src/model/crash_id.dart';
import 'package:fiber_blackbox/src/query/crash_order.dart';
import 'package:fiber_blackbox/src/query/crash_query.dart';
import 'package:fiber_blackbox/src/store/crash_filter.dart';
import 'package:fiber_blackbox/src/store/table/crash_row.dart';
import 'package:fiber_chrono/fiber_chrono.dart';

/// The table of the crashes, `blackbox_crashes`: what is written to it, how
/// it is read, and what tells the reads it changed.
final class BlackboxStore {
  final BlackboxTables _tables;

  /// What tells the reads of each write.
  final ChangeFeed feed = ChangeFeed();

  /// The store of [_tables].
  BlackboxStore(this._tables);

  /// Writes [reports] in one transaction.
  void insert(List<CrashReport> reports) {
    if (reports.isEmpty) return;
    _tables.transaction(() {
      for (final report in reports) {
        _tables.crashes.insert(_draftOf(report)).orThrow();
      }
    });
    feed.changed();
  }

  /// The crashes [query] selects, in its order and up to its limit.
  List<Crash> select(CrashQuery query) {
    final filtered = _tables.crashes.where(crashFilter(query));
    final ordered = switch (query.order) {
      CrashOrder.latestFirst =>
        filtered.order(column: (o) => o.occurredAt, isDescending: true).order(column: (o) => o.id, isDescending: true),
      CrashOrder.oldestFirst => filtered.order(column: (o) => o.occurredAt).order(column: (o) => o.id),
    };
    final limit = query.limit;
    return [for (final row in (limit == null ? ordered : ordered.limit(limit)).get()) _crashOf(row)];
  }

  /// How many crashes [query] selects, whatever its limit.
  int count(CrashQuery query) => _tables.crashes.where(crashFilter(query)).count();

  /// The crashes [query] selects grouped by kind and type, whatever its
  /// order and limit, the most frequent first.
  List<CrashGroup> groups(CrashQuery query) {
    final rows = _tables.crashes
        .where(crashFilter(query))
        .select3(first: (o) => o.kind, second: (o) => o.type, third: (o) => o.occurredAt)
        .get();
    final fatalRows = _tables.crashes
        .where((o) => crashFilter(query)(o)..isFatal.eq(true))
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

  /// Deletes the crashes [query] selects, whatever its order and limit,
  /// and answers how many it deleted.
  int delete(CrashQuery query) {
    final deleted = _tables.crashes.where(crashFilter(query)).delete().orThrow();
    if (deleted > 0) feed.changed();
    return deleted;
  }

  /// The crash [id], `null` when none is kept.
  Crash? byId(CrashId id) {
    final row = _tables.crashes.where((o) => o.id.eq(id.value)).first();
    return row == null ? null : _crashOf(row);
  }

  /// Deletes the crashes that happened before [before], then the oldest
  /// ones past the newest [max], and answers how many it deleted.
  int trim({required DateTime before, required int max}) {
    var deleted = _tables.crashes.where((o) => o.occurredAt.lt(before.toUtc())).delete().orThrow();
    final last = _tables.crashes.all
        .order(column: (o) => o.id, isDescending: true)
        .offset(max)
        .limit(1)
        .select((o) => o.id)
        .get()
        .firstOrNull;
    if (last != null) {
      deleted += _tables.crashes.where((o) => o.id.lte(last)).delete().orThrow();
    }
    if (deleted > 0) feed.changed();
    return deleted;
  }

  /// Closes the table and ends the reads that follow it.
  Future<void> close() async {
    await feed.close();
    _tables.close();
  }

  static CrashRowDraft _draftOf(CrashReport report) => CrashRowDraft(
    occurredAt: report.occurredAt.toUtc(),
    kind: report.kind,
    type: report.type,
    message: report.message,
    stack: report.stack,
    isFatal: report.isFatal,
    platform: report.platform,
    run: report.call?.run,
    sequence: report.call?.sequence,
    service: report.call?.member.service,
    method: report.call?.member.method,
    context: report.context,
  );

  static Crash _crashOf(CrashRow row) => Crash(
    id: CrashId(row.id),
    occurredAt: row.occurredAt,
    kind: row.kind,
    type: row.type,
    message: row.message,
    stack: row.stack,
    isFatal: row.isFatal,
    platform: row.platform,
    call: switch ((row.run, row.sequence)) {
      (final run?, final sequence?) => ServiceCallId(run: run, sequence: sequence),
      _ => null,
    },
    service: row.service,
    method: row.method,
    context: row.context,
  );
}
