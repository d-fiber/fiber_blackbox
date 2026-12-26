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

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fiber_blackbox/gen/database/tables.g.dart';
import 'package:fiber_blackbox/src/blackbox_options.dart';
import 'package:fiber_blackbox/src/capture/crash_report.dart';
import 'package:fiber_blackbox/src/errors/blackbox_error_code.dart';
import 'package:fiber_blackbox/src/errors/blackbox_exception.dart';
import 'package:fiber_blackbox/src/model/crash_kind.dart';
import 'package:fiber_blackbox/src/native/native_crashes.dart';
import 'package:fiber_blackbox/src/store/blackbox_slot.dart';
import 'package:fiber_blackbox/src/store/blackbox_store.dart';
import 'package:fiber_database/fiber_database.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_observable/fiber_observable.dart';
import 'package:sqlite3/common.dart';

/// Starts and stops the capture of the crashes, and writes each crash to
/// its table: 30 days at most, `BlackboxOptions.maxCrashes` at most.
///
/// `fiber_services` starts it with the services; nothing else does:
///
/// ```dart
/// await BlackboxEngine.instance.start();
/// BlackboxEngine.instance.ingest(await pendingFile.readAsString());
/// await BlackboxEngine.instance.stop();
/// ```
///
/// Once started, every error Logan sees uncaught is written: those of
/// Flutter and those of Dart outside a frame. It never throws into the app:
/// a write that fails is logged and the crash lost.
final class BlackboxEngine {
  /// The engine of the app.
  static final BlackboxEngine instance = BlackboxEngine();

  /// How many crashes recorded before the start are kept, to be written at
  /// the start.
  static const int earlyCapacity = 32;

  /// The tag of the warnings it writes to the logs.
  static const LogTag logTag = LogTag('blackbox');
  final ObservableBoolean _isRecording = ObservableBoolean();
  final List<CrashReport> _early = [];
  final Expando<Set<String>> _recorded = Expando('the stack traces an error was already recorded at');
  BlackboxOptions _options = const BlackboxOptions();
  DateTime? _windowStart;
  int _inWindow = 0;
  int _dropped = 0;
  Future<void>? _starting;
  int _generation = 0;

  /// Whether crashes are captured now, and as it changes.
  Observable<bool> get isRecording => _isRecording.observable();

  /// Sets the table up, deletes the crashes older than the options keep,
  /// writes the crashes recorded before, and captures every uncaught error
  /// from now on, as [options] says.
  ///
  /// A `keepFor` longer than 30 days keeps the crashes 30 days and writes a
  /// warning to the logs. [database] and [keys] replace the database file
  /// and the key store of the system, for a test. Calling it while started
  /// does nothing, and calling it while a start sets the table up waits
  /// for that start. A [stop] asked while the table is set up wins: the
  /// table is released again and nothing is captured.
  ///
  /// Throws a [BlackboxException] of code [BlackboxErrorCode.invalidOptions]
  /// for a `keepFor` that is not positive, or a `maxCrashes` or a
  /// `maxPerMinute` below 1, and the `DatabaseSetupError` of the database as
  /// it is.
  Future<void> start({
    BlackboxOptions options = const BlackboxOptions(),
    CommonDatabase? database,
    DatabaseKeyStore keys = const DatabaseKeyStore.secure(),
  }) async {
    _check(options);
    final starting = _starting;
    if (starting != null) return starting;
    if (blackboxSlot.store != null || !options.isEnabled) return;
    final setup = _initialize(options: options, database: database, keys: keys);
    _starting = setup;
    try {
      await setup;
    } finally {
      _starting = null;
    }
  }

  Future<void> _initialize({
    required BlackboxOptions options,
    required CommonDatabase? database,
    required DatabaseKeyStore keys,
  }) async {
    if (options.keepFor > BlackboxOptions.maxKeepFor) {
      Logan.warning(
        message: 'The crashes are kept 30 days at most: keepFor of ${options.keepFor.inDays} days was shortened.',
        tag: logTag,
      );
    }
    final generation = _generation;
    final tables = BlackboxTables();
    await tables.initialize(database: database, keys: keys);
    final store = BlackboxStore(tables);
    if (generation != _generation) {
      await _dispose(store);
      return;
    }
    _options = options;
    blackboxSlot.store = store;
    _trim(store);
    Logan.uncaughtListeners.add(_onUncaught);
    _isRecording.value = true;
    final early = [..._early];
    _early.clear();
    _write(store: store, reports: early);
  }

  /// Writes the crash [error] thrown at [stackTrace] is, with the timed call
  /// it went out of and the device of the moment, and answers whether it
  /// was kept.
  ///
  /// An error already recorded at the same stack trace, as one throw that
  /// reaches two handlers, is not kept again; the same error thrown again
  /// elsewhere, such as a `const` one, is. Past
  /// `BlackboxOptions.maxPerMinute` in the last minute, a crash is not kept;
  /// a clock set back starts a new minute. Before the start, the first
  /// crashes are kept in memory and written at the start.
  bool record({
    required Object error,
    required StackTrace? stackTrace,
    required CrashKind kind,
    required bool isFatal,
  }) {
    if (_isTaggable(error) && !(_recorded[error] ??= {}).add('$stackTrace')) return false;
    return write(
      CrashReport.of(error: error, stackTrace: stackTrace, kind: kind, isFatal: isFatal, occurredAt: clock.now()),
    );
  }

  /// Writes [report], such as the error of a background isolate that only
  /// its text reached, and answers whether it was kept.
  bool write(CrashReport report) {
    final store = blackboxSlot.store;
    if (store == null) {
      if (_early.length >= earlyCapacity) return false;
      _early.add(report);
      return true;
    }
    if (!_isInRate()) return false;
    return _write(store: store, reports: [report]);
  }

  /// Writes the crashes of the native crash file of [text], as the native
  /// side wrote them before the app died, and answers how many it wrote.
  ///
  /// `fiber_services` calls it at the start with the file of the last
  /// launch, then empties the file. Does nothing while stopped.
  int ingest(String text) {
    final store = blackboxSlot.store;
    if (store == null) return 0;
    final reports = parseNativeCrashes(text);
    return _write(store: store, reports: reports) ? reports.length : 0;
  }

  /// Stops the capture and releases the table. Does nothing while stopped,
  /// and never throws.
  Future<void> stop() async {
    _generation++;
    Logan.uncaughtListeners.remove(_onUncaught);
    _isRecording.value = false;
    _windowStart = null;
    _inWindow = 0;
    _dropped = 0;
    final store = blackboxSlot.store;
    if (store == null) return;
    blackboxSlot.store = null;
    await _dispose(store);
  }

  static Future<void> _dispose(BlackboxStore store) async {
    try {
      await store.dispose();
    } on Object catch (failure, stackTrace) {
      _warn(message: 'The table of the crashes could not be released.', failure: failure, stackTrace: stackTrace);
    }
  }

  void _onUncaught(UncaughtError error) => record(
    error: error.error,
    stackTrace: error.stackTrace,
    kind: switch (error.source) {
      UncaughtErrorSource.flutter => CrashKind.flutter,
      UncaughtErrorSource.platform => CrashKind.dart,
    },
    isFatal: false,
  );

  bool _isInRate() {
    final now = clock.now();
    final start = _windowStart;
    if (start == null || now.isBefore(start) || now.difference(start) >= const Duration(minutes: 1)) {
      if (_dropped > 0) {
        Logan.warning(
          message: '$_dropped crashes were not kept: more than ${_options.maxPerMinute} in a minute.',
          tag: logTag,
        );
      }
      _windowStart = now;
      _inWindow = 0;
      _dropped = 0;
    }
    if (_inWindow >= _options.maxPerMinute) {
      _dropped++;
      return false;
    }
    _inWindow++;
    return true;
  }

  bool _write({required BlackboxStore store, required List<CrashReport> reports}) {
    if (reports.isEmpty) return true;
    try {
      store
        ..insert(reports)
        ..trim(before: clock.now().subtract(_options.effectiveKeepFor), max: _options.maxCrashes);
      return true;
    } on Object catch (failure, stackTrace) {
      _warn(message: 'A crash could not be written.', failure: failure, stackTrace: stackTrace);
      return false;
    }
  }

  void _trim(BlackboxStore store) {
    try {
      store.trim(before: clock.now().subtract(_options.effectiveKeepFor), max: _options.maxCrashes);
    } on Object catch (failure, stackTrace) {
      _warn(message: 'The old crashes could not be deleted.', failure: failure, stackTrace: stackTrace);
    }
  }

  static bool _isTaggable(Object error) => error is! num && error is! String && error is! bool && error is! Record;

  static void _check(BlackboxOptions options) {
    if (options.keepFor <= Duration.zero) {
      throw BlackboxException(
        code: BlackboxErrorCode.invalidOptions,
        message: 'keepFor is ${options.keepFor}: give a positive duration, 30 days at most.',
      );
    }
    if (options.maxCrashes < 1) {
      throw BlackboxException(
        code: BlackboxErrorCode.invalidOptions,
        message: 'maxCrashes is ${options.maxCrashes}: give 1 or more.',
      );
    }
    if (options.maxPerMinute < 1) {
      throw BlackboxException(
        code: BlackboxErrorCode.invalidOptions,
        message: 'maxPerMinute is ${options.maxPerMinute}: give 1 or more.',
      );
    }
  }

  static void _warn({required String message, required Object failure, required StackTrace stackTrace}) =>
      Logan.warning(message: message, error: failure, stackTrace: stackTrace, tag: logTag);
}
