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
import 'package:fiber_blackbox/src/model/crash_id.dart';
import 'package:fiber_blackbox/src/query/crash_query.dart';
import 'package:fiber_blackbox/src/store/stored_crash_at_key.dart';
import 'package:fiber_blackbox/src/store/stored_crash_selection.dart';

/// The table of the crashes, `blackbox_crashes`: what is written to it, how
/// it is read, and what tells the reads it changed.
///
/// ```dart
/// final store = BlackboxStore(tables);
/// store.insert(reports);
/// final fatal = store.where(const CrashQuery(isFatal: true)).get();
/// final crash = store.key(id).get();
/// await store.dispose();
/// ```
final class BlackboxStore {
  final BlackboxTables _tables;

  /// What tells the reads of each write.
  final ChangeFeed feed = ChangeFeed();

  /// The store of [_tables], initialized.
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

  /// The crashes [query] selects.
  ///
  /// Throws a `BlackboxException` of code `invalidQuery` when an operation
  /// runs a query that cannot run.
  StoredCrashSelection where(CrashQuery query) => StoredCrashSelection(tables: _tables, feed: feed, query: query);

  /// The crash [id].
  StoredCrashAtKey key(CrashId id) => StoredCrashAtKey(tables: _tables, id: id);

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

  /// Releases the table and ends the reads that follow it.
  Future<void> dispose() async {
    await feed.close();
    await _tables.dispose();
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
}
