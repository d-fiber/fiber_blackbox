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

import 'package:fiber_database/testing.dart';
import 'package:fiber_services_blackbox/fiber_services_blackbox.dart';
import 'package:flutter_test/flutter_test.dart';

final Blackbox _blackbox = Blackbox.instance;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => _blackbox.initialize(database: inMemoryDatabase(), keys: MemoryKeyStore()));
  tearDown(_blackbox.dispose);

  test('an error a service keeps is read back by kind and type', () {
    // Arrange
    const error = FormatException('bad cart');

    // Act
    final isKept = _blackbox.record(error: error, stackTrace: StackTrace.current);

    // Assert
    expect(isKept, isTrue);
    expect(_blackbox.isRecording.value, isTrue);
    expect(_blackbox.kind(CrashKind.dart).value.single.message, 'FormatException: bad cart');
    expect(_blackbox.type('FormatException').count.value, 1);
    expect(_blackbox.latest(1).value, hasLength(1));
    expect(_blackbox.all.groups.value.single.crashes, 1);
  });

  test('an isolate error and the native crash file are kept', () {
    // Arrange
    final text = '{"kind":"signal","type":"SIGABRT","time":${DateTime.utc(2026, 12, 20).millisecondsSinceEpoch}}';

    // Act
    final isKept = _blackbox.recordIsolate(message: 'job sync died', stack: '#0 main');
    final ingested = _blackbox.ingest(text);

    // Assert
    final isolate = _blackbox.kind(CrashKind.isolate).value.single;
    expect(isKept, isTrue);
    expect(ingested, 1);
    expect(isolate.type, 'RemoteError');
    expect(isolate.stack, '#0 main');
    expect(_blackbox.fatal.value.single.type, 'SIGABRT');
  });

  test('the crashes are read and deleted after, before and between dates', () {
    // Arrange
    _blackbox.record(error: StateError('now'));
    final occurredAt = _blackbox.all.value.single.occurredAt;

    // Act
    final after = _blackbox.after(occurredAt).count.value;
    final before = _blackbox.before(occurredAt).count.value;
    final deleted = _blackbox.between(start: occurredAt, end: occurredAt.add(const Duration(seconds: 1))).delete();

    // Assert
    expect(after, 1);
    expect(before, 0);
    expect(deleted, 1);
    expect(_blackbox.all.count.value, 0);
  });

  test('the crashes by service, offline and by id are read', () {
    // Arrange
    _blackbox.record(error: StateError('kept'));
    final id = _blackbox.all.value.single.id;

    // Act
    final byService = _blackbox.service('CartService').count.value;
    final byMethod = _blackbox.method(service: 'CartService', method: 'load').count.value;
    final offline = _blackbox.offline.count.value;
    final crash = _blackbox.key(id).value;

    // Assert
    expect([byService, byMethod, offline], [0, 0, 0]);
    expect(crash?.message, 'Bad state: kept');
  });

  test('isInitialized is true once initialized, and false once disposed', () async {
    // Arrange
    final isInitializedBefore = _blackbox.isInitialized.value;

    // Act
    await _blackbox.dispose();

    // Assert
    expect(isInitializedBefore, isTrue);
    expect(_blackbox.isInitialized.value, isFalse);
  });
}
