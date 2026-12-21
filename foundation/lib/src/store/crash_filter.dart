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
import 'package:fiber_blackbox/src/errors/blackbox_error_code.dart';
import 'package:fiber_blackbox/src/errors/blackbox_exception.dart';
import 'package:fiber_blackbox/src/query/crash_query.dart';

/// The conditions of [query] on the table of the crashes.
///
/// It always holds a condition on the row id, which every row meets, so that
/// a query without filter still reads and deletes through the same path.
///
/// Throws a [BlackboxException] of code [BlackboxErrorCode.invalidQuery]
/// when [query] cannot run.
CrashRowWhere Function(CrashRowWhere o) crashFilter(CrashQuery query) {
  checkCrashQuery(query);
  return (o) {
    o.id.gt(0);
    if (query.from case final from?) o.occurredAt.gte(from.toUtc());
    if (query.to case final to?) o.occurredAt.lt(to.toUtc());
    if (query.kinds case final kinds?) o.kind.isIn(kinds);
    if (query.types case final types?) o.type.isIn(types);
    if (query.isFatal case final isFatal?) o.isFatal.eq(isFatal);
    if (query.services case final services?) o.service.isIn(services);
    if (query.method case final method?) o.method.eq(method);
    if (query.reachabilities case final reachabilities?) o.context.reachability.isIn(reachabilities);
    if (query.isPowerSaving case final isPowerSaving?) o.context.isPowerSaving.eq(isPowerSaving);
    if (query.maxBatteryLevel case final level?) o.context.batteryLevel.lte(level);
    if (query.isForeground case final isForeground?) o.context.isForeground.eq(isForeground);
    return o;
  };
}

/// Throws a [BlackboxException] of code [BlackboxErrorCode.invalidQuery]
/// when [query] has a negative limit, or an end before its start.
void checkCrashQuery(CrashQuery query) {
  final limit = query.limit;
  if (limit != null && limit < 0) {
    throw BlackboxException(code: BlackboxErrorCode.invalidQuery, message: 'The limit is $limit: give 0 or more.');
  }
  final from = query.from;
  final to = query.to;
  if (from != null && to != null && to.isBefore(from)) {
    throw BlackboxException(
      code: BlackboxErrorCode.invalidQuery,
      message: 'The end $to is before the start $from: give an end at or after the start.',
    );
  }
}
