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

import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fiber_blackbox/fiber_blackbox.dart';
import 'package:fiber_blackbox/gen/database/tables.g.dart';
import 'package:fiber_chrono/fiber_chrono.dart';
import 'package:fiber_database/testing.dart';
import 'package:fiber_log/fiber_log.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';

final DateTime _start = DateTime.utc(2026, 12, 21, 10);

final class _Customer with Parity {
  final String email;

  _Customer(this.email);

  @override
  void props(ParityProps props) => props.value(name: 'email', value: email);
}

Future<void> _startEngine({BlackboxOptions options = const BlackboxOptions()}) => withClock(
  Clock.fixed(_start),
  () => BlackboxEngine.instance.start(options: options, database: inMemoryDatabase(), keys: MemoryKeyStore()),
);

bool _recordAt({
  required DateTime now,
  required Object error,
  CrashKind kind = CrashKind.dart,
  bool isFatal = false,
  StackTrace? stackTrace,
}) => withClock(
  Clock.fixed(now),
  () => BlackboxEngine.instance.record(
    error: error,
    stackTrace: stackTrace ?? StackTrace.current,
    kind: kind,
    isFatal: isFatal,
  ),
);

/// An error whose message is [text].
final class _Said implements Exception {
  final String text;

  const _Said(this.text);

  @override
  String toString() => text;
}

void _throwBadFormat() => throw const FormatException('bad');

/// The error [thrower] throws.
Object _caught(void Function() thrower) {
  try {
    thrower();
  } on Object catch (error) {
    return error;
  }
  throw StateError('nothing thrown');
}

List<Crash> _read([CrashQuery query = const CrashQuery()]) => CrashSelection(query).value;

final MemoryKeyStore _keys = MemoryKeyStore();

/// Starts the engine at [now] on [database], which a later start opens again.
Future<void> _launchAt({
  required DateTime now,
  required CommonDatabase database,
  BlackboxOptions options = const BlackboxOptions(),
}) =>
    withClock(Clock.fixed(now), () => BlackboxEngine.instance.start(options: options, database: database, keys: _keys));

/// Keeps a crash recorded at the first launch in [database], then stops the
/// engine as the app closes.
Future<void> _keepOldCrash(CommonDatabase database) async {
  final held = BlackboxTables();
  await held.initialize(database: database, keys: _keys);
  addTearDown(held.dispose);
  await _launchAt(now: _start, database: database);
  _recordAt(now: _start, error: StateError('old'));
  await BlackboxEngine.instance.stop();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => Logan.initializeConsole(isPrintingToConsole: false));
  tearDownAll(Logan.dispose);

  tearDown(() async {
    await BlackboxEngine.instance.stop();
    DeviceSnapshots.instance.current = DeviceSnapshot.unknown;
  });

  test('an error recorded is read back with its type, message, stack and device', () async {
    // Arrange
    await _startEngine();
    DeviceSnapshots.instance.current = const DeviceSnapshot(batteryLevel: 9, isPowerSaving: true);

    // Act
    final isKept = _recordAt(now: _start, error: StateError('cart is empty'));

    // Assert
    final crash = _read().single;
    expect(isKept, isTrue);
    expect(crash.type, 'StateError');
    expect(crash.message, 'Bad state: cart is empty');
    expect(crash.stack, isNotEmpty);
    expect(crash.kind, CrashKind.dart);
    expect(crash.isFatal, isFalse);
    expect(crash.occurredAt, _start);
    expect(crash.platform, CrashPlatform.current);
    expect(crash.context.batteryLevel, 9);
    expect(crash.call, isNull);
  });

  test('an error out of a timed call names that call', () async {
    // Arrange
    await _startEngine();
    ChronoRecorder.instance.start(now: _start, capacity: 16);
    addTearDown(ChronoRecorder.instance.stop);
    Object? error;
    try {
      ChronoRecorder.instance.sync<void>(
        member: const ChronoMember(service: 'CartService', method: 'checkout'),
        call: () => throw const FormatException('refused'),
      );
    } on FormatException catch (thrown) {
      error = thrown;
    }

    // Act
    _recordAt(now: _start, error: error!);

    // Assert
    final crash = _read().single;
    expect(crash.service, 'CartService');
    expect(crash.method, 'checkout');
    expect(crash.call, isNotNull);
    expect(_read(const CrashQuery(services: ['CartService'], method: 'checkout')), hasLength(1));
  });

  test('the message of an object with Parity is not kept', () async {
    // Arrange
    await _startEngine();

    // Act
    _recordAt(now: _start, error: _Customer('someone@example.com'));

    // Assert
    final crash = _read().single;
    expect(crash.type, '_Customer');
    expect(crash.message, isEmpty);
  });

  test('the same error recorded twice is kept once', () async {
    // Arrange
    await _startEngine();
    final error = StateError('twice');
    final stackTrace = StackTrace.current;

    // Act
    final isFirstKept = _recordAt(now: _start, error: error, stackTrace: stackTrace);
    final isSecondKept = _recordAt(now: _start, error: error, stackTrace: stackTrace);

    // Assert
    expect([isFirstKept, isSecondKept], [true, false]);
    expect(CrashSelection(const CrashQuery()).count.value, 1);
  });

  test('past the crashes of a minute, the others are counted in a warning', () async {
    // Arrange
    await _startEngine(options: const BlackboxOptions(maxPerMinute: 2));
    final before = Logan.recentEntries.value.length;

    // Act
    final kept = [for (var index = 0; index < 3; index++) _recordAt(now: _start, error: 'crash $index')];
    final isLaterKept = _recordAt(now: _start.add(const Duration(minutes: 1)), error: 'crash 3');

    // Assert
    final warnings = Logan.recentEntries.value.skip(before).where((entry) => entry.tag == BlackboxEngine.logTag);
    expect(kept, [true, true, false]);
    expect(isLaterKept, isTrue);
    expect(warnings.single.message, '1 crashes were not kept: more than 2 in a minute.');
  });

  test('the crashes recorded before the start are written at the start, up to the early capacity', () async {
    // Arrange
    final kept = [
      for (var index = 0; index <= BlackboxEngine.earlyCapacity; index++) _recordAt(now: _start, error: 'early $index'),
    ];

    // Act
    await _startEngine(options: const BlackboxOptions(maxPerMinute: 100));

    // Assert
    expect(kept.where((isKept) => isKept), hasLength(BlackboxEngine.earlyCapacity));
    expect(CrashSelection(const CrashQuery()).count.value, BlackboxEngine.earlyCapacity);
  });

  test('the uncaught errors Logan sees are written, of Flutter and of Dart', () async {
    // Arrange
    await _startEngine();

    // Act
    for (final listener in [...Logan.uncaughtListeners]) {
      listener(
        UncaughtError(error: StateError('build'), stackTrace: null, source: UncaughtErrorSource.flutter, message: 'x'),
      );
      listener(
        UncaughtError(error: StateError('async'), stackTrace: null, source: UncaughtErrorSource.platform, message: 'y'),
      );
    }

    // Assert
    expect(_read(const CrashQuery(kinds: [CrashKind.flutter])).single.message, 'Bad state: build');
    expect(_read(const CrashQuery(kinds: [CrashKind.dart])).single.stack, isNull);
  });

  test('the native crash file is written, its broken lines skipped', () async {
    // Arrange
    await _startEngine();
    final context = nativeCrashContext(const DeviceSnapshot(reachability: SnapshotReachability.offline));
    final text = [
      '{"kind":"signal","type":"SIGSEGV","time":${_start.millisecondsSinceEpoch},"platform":"ios","context":$context}',
      jsonEncode({
        'kind': 'nativeException',
        'type': 'java.lang.IllegalStateException',
        'time': _start.millisecondsSinceEpoch + 1,
        'message': 'closed',
        'stack': 'at Main.run',
      }),
      '{"kind":"signal","type":"SIGABRT","ti',
      '[1, 2]',
      '{"kind":"oom","type":"x","time":1}',
    ].join('\n');

    // Act
    final written = BlackboxEngine.instance.ingest(text);

    // Assert
    final crashes = _read(const CrashQuery(order: CrashOrder.oldestFirst));
    expect(written, 2);
    expect(crashes.first.kind, CrashKind.signal);
    expect(crashes.first.platform, CrashPlatform.ios);
    expect(crashes.first.context.isOffline, isTrue);
    expect(crashes.first.message, isEmpty);
    expect(crashes.last.kind, CrashKind.nativeException);
    expect(crashes.last.message, 'closed');
    expect(crashes.last.stack, 'at Main.run');
    expect(crashes.last.context, DeviceSnapshot.unknown);
    expect(crashes.every((crash) => crash.isFatal), isTrue);
  });

  test('the crashes are read and deleted by date, kind, type, outcome and device', () async {
    // Arrange
    await _startEngine();
    _recordAt(now: _start, error: StateError('a'));
    DeviceSnapshots.instance.current = const DeviceSnapshot(
      reachability: SnapshotReachability.offline,
      batteryLevel: 5,
      isPowerSaving: true,
      isForeground: false,
    );
    _recordAt(
      now: _start.add(const Duration(hours: 1)),
      error: const FormatException('b'),
      kind: CrashKind.flutter,
      isFatal: true,
    );
    final middle = _start.add(const Duration(minutes: 30));

    // Act
    final after = _read(CrashQuery(from: middle));
    final before = _read(CrashQuery(to: middle));
    final between = CrashSelection(CrashQuery(from: _start, to: middle)).count.value;
    final device = _read(
      const CrashQuery(
        reachabilities: [SnapshotReachability.offline],
        maxBatteryLevel: 10,
        isPowerSaving: true,
        isForeground: false,
      ),
    );
    final typed = _read(const CrashQuery(types: ['StateError'], isFatal: false));
    final latest = _read(const CrashQuery(limit: 1));
    final groups = CrashSelection(const CrashQuery()).groups.value;
    final deleted = CrashSelection(CrashQuery(to: middle)).delete();

    // Assert
    expect(after.single.type, 'FormatException');
    expect(before.single.type, 'StateError');
    expect(between, 1);
    expect(device.single.isFatal, isTrue);
    expect(typed.single.kind, CrashKind.dart);
    expect(latest.single.type, 'FormatException');
    expect(groups.map((group) => group.type).toList(), unorderedEquals(['StateError', 'FormatException']));
    expect(groups.firstWhere((group) => group.type == 'FormatException').fatal, 1);
    expect(deleted, 1);
    expect(CrashSelection(const CrashQuery()).count.value, 1);
  });

  test('the groups count each kind and type, the most frequent first', () async {
    // Arrange
    await _startEngine();
    _recordAt(now: _start, error: StateError('a'));
    _recordAt(now: _start.add(const Duration(minutes: 2)), error: StateError('b'));
    _recordAt(now: _start.subtract(const Duration(minutes: 2)), error: StateError('c'));
    _recordAt(now: _start, error: const FormatException('d'));

    // Act
    final groups = CrashSelection(const CrashQuery()).groups.value;

    // Assert
    expect(groups.first.type, 'StateError');
    expect(groups.first.crashes, 3);
    expect(groups.first.firstAt, _start.subtract(const Duration(minutes: 2)));
    expect(groups.first.lastAt, _start.add(const Duration(minutes: 2)));
  });

  test('a crash is read by its id, null once deleted', () async {
    // Arrange
    await _startEngine();
    _recordAt(now: _start, error: StateError('a'));
    final id = _read().single.id;

    // Act
    final found = CrashAtKey(id).value;
    CrashSelection(const CrashQuery()).delete();
    final gone = CrashAtKey(id).value;

    // Assert
    expect(found?.id, id);
    expect(gone, isNull);
  });

  test('a selection followed on its stream gives each change', () async {
    // Arrange
    await _startEngine();
    final counts = <int>[];
    final subscription = CrashSelection(const CrashQuery()).count.stream.listen(counts.add);
    await pumpEventQueue();

    // Act
    _recordAt(now: _start, error: StateError('a'));
    await pumpEventQueue();

    // Assert
    expect(counts, [0, 1]);
    await subscription.cancel();
  });

  test('a query that cannot run, and a read before the start, are refused', () async {
    // Arrange
    final early = CrashSelection(const CrashQuery());
    Object? notStarted;
    try {
      early.value;
    } on BlackboxException catch (error) {
      notStarted = error;
    }
    await _startEngine();

    // Act
    Object? negative;
    Object? reversed;
    try {
      CrashSelection(const CrashQuery(limit: -1)).delete();
    } on BlackboxException catch (error) {
      negative = error;
    }
    try {
      CrashSelection(CrashQuery(from: _start, to: _start.subtract(const Duration(days: 1)))).value;
    } on BlackboxException catch (error) {
      reversed = error;
    }

    // Assert
    expect((notStarted as BlackboxException?)?.code, BlackboxErrorCode.notInitialized);
    expect((negative as BlackboxException?)?.code, BlackboxErrorCode.invalidQuery);
    expect((reversed as BlackboxException?)?.code, BlackboxErrorCode.invalidQuery);
  });

  test('options out of their bounds are refused, a longer keepFor shortened with a warning', () async {
    // Arrange
    final before = Logan.recentEntries.value.length;
    final refused = <BlackboxErrorCode>[];

    // Act
    for (final options in const [
      BlackboxOptions(keepFor: Duration.zero),
      BlackboxOptions(maxCrashes: 0),
      BlackboxOptions(maxPerMinute: 0),
    ]) {
      try {
        await _startEngine(options: options);
      } on BlackboxException catch (error) {
        refused.add(error.code);
      }
    }
    await _startEngine(options: const BlackboxOptions(keepFor: Duration(days: 45)));

    // Assert
    final warnings = Logan.recentEntries.value.skip(before).where((entry) => entry.tag == BlackboxEngine.logTag);
    expect(refused, List.filled(3, BlackboxErrorCode.invalidOptions));
    expect(warnings.single.message, contains('30 days at most'));
    expect(BlackboxEngine.instance.isRecording.value, isTrue);
    expect(const BlackboxOptions(keepFor: Duration(days: 45)).effectiveKeepFor, BlackboxOptions.maxKeepFor);
  });

  test('disabled, the capture does not start', () async {
    // Arrange
    const options = BlackboxOptions(isEnabled: false);

    // Act
    await _startEngine(options: options);

    // Assert
    expect(BlackboxEngine.instance.isRecording.value, isFalse);
    expect(BlackboxEngine.instance.ingest('{}'), 0);
  });

  test('the oldest crashes past maxCrashes and past keepFor are deleted', () async {
    // Arrange
    await _startEngine(options: const BlackboxOptions(maxCrashes: 2, keepFor: Duration(days: 1)));
    _recordAt(now: _start, error: StateError('a'));
    _recordAt(now: _start, error: StateError('b'));
    _recordAt(now: _start, error: StateError('c'));
    final full = CrashSelection(const CrashQuery()).count.value;

    // Act
    _recordAt(now: _start.add(const Duration(days: 2)), error: StateError('d'));

    // Assert
    expect(full, 2);
    expect(_read().single.message, 'Bad state: d');
  });

  test('a crash older than 30 days is deleted at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCrash(database);

    // Act
    await _launchAt(now: _start.add(const Duration(days: 31)), database: database);

    // Assert
    expect(_read(), isEmpty);
  });

  test('a crash of the last 30 days is kept at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCrash(database);

    // Act
    await _launchAt(now: _start.add(const Duration(days: 29)), database: database);

    // Assert
    expect(_read().single.message, 'Bad state: old');
  });

  test('a keepFor of 7 days deletes a crash of 8 days ago at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCrash(database);

    // Act
    await _launchAt(
      now: _start.add(const Duration(days: 8)),
      database: database,
      options: const BlackboxOptions(keepFor: Duration(days: 7)),
    );

    // Assert
    expect(_read(), isEmpty);
  });

  test('a keepFor of 7 days keeps a crash of 6 days ago at the next start', () async {
    // Arrange
    final database = inMemoryDatabase();
    await _keepOldCrash(database);

    // Act
    await _launchAt(
      now: _start.add(const Duration(days: 6)),
      database: database,
      options: const BlackboxOptions(keepFor: Duration(days: 7)),
    );

    // Assert
    expect(_read().single.message, 'Bad state: old');
  });

  test('a table that cannot be read fails as unavailable, and a crash is then lost', () async {
    // Arrange
    final database = inMemoryDatabase();
    await withClock(
      Clock.fixed(_start),
      () => BlackboxEngine.instance.start(database: database, keys: MemoryKeyStore()),
    );
    database.close();

    // Act
    Object? failure;
    try {
      _read();
    } on BlackboxException catch (error) {
      failure = error;
    }
    final isKept = _recordAt(now: _start, error: StateError('lost'));

    // Assert
    expect((failure as BlackboxException?)?.code, BlackboxErrorCode.unavailable);
    expect(isKept, isFalse);
  });

  test('a native line whose time is not a date is skipped, and the lines around it are kept', () async {
    // Arrange
    await _startEngine();
    final text = [
      _nativeLine(time: 9000000000000000, type: 'SIGSEGV'),
      _nativeLine(time: _start.millisecondsSinceEpoch, type: 'SIGABRT'),
      _nativeLine(time: -9000000000000000, type: 'SIGBUS'),
    ].join('\n');

    // Act
    final written = withClock(Clock.fixed(_start), () => BlackboxEngine.instance.ingest(text));

    // Assert
    expect(written, 1);
    expect(_read().single.type, 'SIGABRT');
  });

  test('a native crash file of random lines never throws', () async {
    // Arrange
    await _startEngine();
    final random = Random(162);
    final values = <Object?>[
      null,
      true,
      'signal',
      'nativeException',
      -1,
      0,
      1.5,
      9007199254740992,
      -9000000000000000,
      9000000000000000,
      _start.millisecondsSinceEpoch,
      '\u0000',
      '\uD800',
      <Object?>[],
      <String, Object?>{'batteryLevel': 'full'},
    ];
    Object? pick() => values[random.nextInt(values.length)];
    final lines = [
      for (var index = 0; index < 500; index++)
        jsonEncode({'kind': pick(), 'type': pick(), 'time': pick(), 'message': pick(), 'context': pick()}),
    ];

    // Act
    int act() => withClock(Clock.fixed(_start), () => BlackboxEngine.instance.ingest(lines.join('\n')));

    // Assert
    expect(act, returnsNormally);
  });

  test('a clock set back starts a new minute for the rate of the crashes', () async {
    // Arrange
    await _startEngine(options: const BlackboxOptions(maxPerMinute: 1));
    _recordAt(now: _start, error: StateError('first'));
    final setBack = _start.subtract(const Duration(hours: 1));

    // Act
    final isFirstAfterSetBackKept = _recordAt(now: setBack, error: StateError('second'));
    final isLaterKept = _recordAt(now: setBack.add(const Duration(minutes: 5)), error: StateError('third'));

    // Assert
    expect(isFirstAfterSetBackKept, isTrue);
    expect(isLaterKept, isTrue);
  });

  test('two starts at once leave a single listener of uncaught errors, and none once stopped', () async {
    // Arrange
    final before = Logan.uncaughtListeners.length;
    final first = _startEngine();
    final second = _startEngine();
    await Future.wait([first, second]);
    final whileStarted = Logan.uncaughtListeners.length;

    // Act
    await BlackboxEngine.instance.stop();

    // Assert
    expect(whileStarted, before + 1);
    expect(Logan.uncaughtListeners, hasLength(before));
  });

  test('a stop asked while the start opens the table leaves the capture stopped', () async {
    // Arrange
    final before = Logan.uncaughtListeners.length;
    final starting = _startEngine();

    // Act
    await BlackboxEngine.instance.stop();
    await starting;

    // Assert
    expect(BlackboxEngine.instance.isRecording.value, isFalse);
    expect(Logan.uncaughtListeners, hasLength(before));
    expect(_read, throwsA(isA<BlackboxException>()));
  });

  test('the crashes kept never pass maxCrashes, even in a burst', () async {
    // Arrange
    await _startEngine(options: const BlackboxOptions(maxCrashes: 5, maxPerMinute: 1000));

    // Act
    for (var index = 0; index < 40; index++) {
      _recordAt(now: _start, error: StateError('burst $index'));
    }

    // Assert
    final crashes = _read();
    expect(crashes, hasLength(5));
    expect(crashes.first.message, contains('burst 39'));
  });

  test('the same const error thrown twice from two places is kept twice', () async {
    // Arrange
    await _startEngine();
    final first = _caught(_throwBadFormat);
    final second = _caught(_throwBadFormat);

    // Act
    _recordAt(now: _start, error: first);
    final isSecondKept = _recordAt(now: _start.add(const Duration(minutes: 10)), error: second);

    // Assert
    expect(isSecondKept, isTrue);
    expect(_read(), hasLength(2));
  });

  test('a message cut at its most characters never ends on half an emoji', () async {
    // Arrange
    await _startEngine();
    final message = '${'a' * (CrashReport.maxMessage - 1)}\u{1F600}';

    // Act
    _recordAt(now: _start, error: _Said(message));
    final stored = _read().single.message;

    // Assert
    expect(stored, 'a' * (CrashReport.maxMessage - 1));
  });
}

String _nativeLine({required int time, required String type}) =>
    jsonEncode({'kind': 'signal', 'type': type, 'time': time, 'message': 'segfault'});
