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

import 'package:clock/clock.dart';
import 'package:fiber_blackbox/fiber_blackbox.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:sqlite3/common.dart';

/// The crashes of the app: every error nothing caught, of Dart, of Flutter,
/// of a background isolate and of the native code, with the service call
/// it went out of and the device of the moment, kept on the device 30 days
/// at most.
///
/// Nothing is written by hand: `fiber_services` starts the capture with the
/// services, and reads the crashes the native side wrote as the app died at
/// the next launch. A service reads them, to show a diagnostic screen or to
/// clean them up:
///
/// ```dart
/// final last = Blackbox.instance.latest(10).value;
/// Blackbox.instance.fatal.count.stream.listen(showFatalCount);
/// Blackbox.instance.type('StateError').groups.value;
/// Blackbox.instance.before(DateTime.now().subtract(const Duration(days: 7))).delete();
/// ```
///
/// Each read is a [CrashSelection]: `value` now, `stream` as crashes are
/// written or deleted, `count`, `groups` per kind and type and `delete`.
/// A time names an instant; a start is included and an end excluded, so
/// two ranges that meet never give a crash twice.
///
/// An error a service catches and still wants kept is written with
/// [record].
///
/// Every read and delete throws a [BlackboxException]: of code
/// `notInitialized` before the services start, `invalidQuery` for a query
/// that cannot run, and `unavailable` when the table cannot be read.
final class Blackbox {
  /// The crashes of the app.
  static final Blackbox instance = Blackbox();

  /// Whether crashes are captured now, and as it changes.
  Observable<bool> get isRecording => BlackboxEngine.instance.isRecording;

  /// Whether [initialize] has started the capture, and as it changes: the
  /// reads throw a [BlackboxException] of code `notInitialized` while it is
  /// `false`, before [initialize], after [dispose] and when the options
  /// turn the capture off.
  ///
  /// ```dart
  /// if (Blackbox.instance.isInitialized.value) showGroups(Blackbox.instance.all.groups.value);
  /// ```
  Observable<bool> get isInitialized => BlackboxEngine.instance.isRecording;

  /// Every crash kept, the latest first.
  CrashSelection get all => where(const CrashQuery());

  /// The [count] last crashes, the latest first.
  CrashSelection latest(int count) => where(CrashQuery(limit: count));

  /// The crashes from [start], included, to [end], excluded, the latest
  /// first.
  CrashSelection between({required DateTime start, required DateTime end}) => where(CrashQuery(from: start, to: end));

  /// The crashes at [time] or after, the latest first.
  CrashSelection after(DateTime time) => where(CrashQuery(from: time));

  /// The crashes before [time], excluded, the latest first.
  CrashSelection before(DateTime time) => where(CrashQuery(to: time));

  /// The crashes of [kind], the latest first.
  CrashSelection kind(CrashKind kind) => where(CrashQuery(kinds: [kind]));

  /// The crashes of [type], such as `StateError` or `SIGSEGV`, the latest
  /// first.
  CrashSelection type(String type) => where(CrashQuery(types: [type]));

  /// The crashes that went out of a call of the contract [service], the
  /// latest first.
  CrashSelection service(String service) => where(CrashQuery(services: [service]));

  /// The crashes that went out of a call of [service].[method], the latest
  /// first.
  CrashSelection method({required String service, required String method}) =>
      where(CrashQuery(services: [service], method: method));

  /// The crashes that ended the app, the latest first.
  CrashSelection get fatal => where(const CrashQuery(isFatal: true));

  /// The crashes that happened while the internet did not answer, the
  /// latest first.
  CrashSelection get offline =>
      where(const CrashQuery(reachabilities: [SnapshotReachability.offline, SnapshotReachability.captive]));

  /// The crashes [query] selects.
  CrashSelection where(CrashQuery query) => CrashSelection(query);

  /// The crash [id], `null` when it is not kept.
  CrashAtKey key(CrashId id) => CrashAtKey(id);

  /// Keeps [error], thrown at [stackTrace], as a crash that did not end
  /// the app, and answers whether it was kept: an error a service caught
  /// and still wants to see.
  ///
  /// ```dart
  /// try {
  ///   await sync();
  /// } on SyncException catch (error, stackTrace) {
  ///   Blackbox.instance.record(error: error, stackTrace: stackTrace);
  /// }
  /// ```
  bool record({required Object error, StackTrace? stackTrace}) =>
      BlackboxEngine.instance.record(error: error, stackTrace: stackTrace, kind: CrashKind.dart, isFatal: false);

  /// Keeps the error of a background isolate that only its text reached,
  /// such as a job that died: what `fiber_services` calls.
  bool recordIsolate({required String message, String? stack, String type = 'RemoteError'}) =>
      BlackboxEngine.instance.write(
        CrashReport(
          occurredAt: clock.now(),
          kind: CrashKind.isolate,
          type: type,
          message: message,
          stack: stack,
          isFatal: false,
          platform: CrashPlatform.current,
          context: DeviceSnapshots.instance.current,
        ),
      );

  /// Writes the crashes of the native crash file of [text], and answers how
  /// many it wrote: what `fiber_services` calls at the start with the file
  /// of the last launch.
  int ingest(String text) => BlackboxEngine.instance.ingest(text);

  /// Starts the capture, as [options] says: `fiber_services` calls it.
  ///
  /// [database] and [keys] replace the database file and the key store of
  /// the system, for a test. Throws a [BlackboxException] of code
  /// `invalidOptions` for options out of their bounds.
  Future<void> initialize({
    BlackboxOptions options = const BlackboxOptions(),
    CommonDatabase? database,
    DatabaseKeyStore keys = const DatabaseKeyStore.secure(),
  }) => BlackboxEngine.instance.start(options: options, database: database, keys: keys);

  /// Stops the capture and releases the table.
  Future<void> dispose() => BlackboxEngine.instance.stop();
}
