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

import 'package:collection/collection.dart';
import 'package:fiber_blackbox/src/errors/blackbox_exception.dart';
import 'package:fiber_blackbox/src/model/crash.dart';
import 'package:fiber_blackbox/src/model/crash_group.dart';
import 'package:fiber_blackbox/src/model/crash_id.dart';
import 'package:fiber_blackbox/src/query/crash_query.dart';
import 'package:fiber_blackbox/src/read/blackbox_observable.dart';
import 'package:fiber_blackbox/src/store/blackbox_slot.dart';
import 'package:fiber_blackbox/src/store/crash_filter.dart';

/// The crashes of one query, such as `Blackbox.instance.before(cutoff)`:
/// a read of the crashes themselves, of their [count] and of their
/// [groups], and their [delete].
///
/// ```dart
/// final lastDay = Blackbox.instance.after(DateTime.now().subtract(const Duration(days: 1)));
/// final crashes = lastDay.value;
/// lastDay.groups.stream.listen(showGroups);
/// Blackbox.instance.before(DateTime.now().subtract(const Duration(days: 2))).delete();
/// ```
///
/// [value] gives the crashes in the order of the query and up to its limit;
/// [count], [groups] and [delete] read its filters only.
final class CrashSelection extends BlackboxObservable<List<Crash>> {
  /// The query of the selection.
  final CrashQuery query;

  /// The crashes [query] selects.
  CrashSelection(this.query) : super(read: (store) => store.select(query), same: const ListEquality<Crash>().equals);

  /// The crash [id], `null` when it is not kept.
  static BlackboxObservable<Crash?> byId(CrashId id) => BlackboxObservable(read: (store) => store.byId(id));

  /// How many crashes match, whatever the limit.
  BlackboxObservable<int> get count => BlackboxObservable(read: (store) => store.count(query));

  /// The crashes that match grouped by kind and type, the most frequent
  /// first, whatever the order and the limit.
  BlackboxObservable<List<CrashGroup>> get groups =>
      BlackboxObservable(read: (store) => store.groups(query), same: const ListEquality<CrashGroup>().equals);

  /// Deletes the crashes that match, whatever the order and the limit, and
  /// answers how many it deleted.
  ///
  /// Throws a [BlackboxException] of code `notInitialized` when the capture
  /// is stopped, `invalidQuery` when [query] cannot run, and `unavailable`
  /// when the table cannot be written.
  int delete() {
    checkCrashQuery(query);
    return blackboxSlot.read<int>((store) => store.delete(query));
  }
}
