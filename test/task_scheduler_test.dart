import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/core/service/memory_scheduler.dart';
import 'package:tsacdop_fork/core/service/task_scheduler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(MemoryScheduler.enterForeground);

  test(
    'coalesces concurrent work and allows another run after completion',
    () async {
      final completer = Completer<int>();
      var executions = 0;
      Future<int> work() {
        executions++;
        return completer.future;
      }

      final first = TaskScheduler.coalesce('coalesce-test', work);
      final second = TaskScheduler.coalesce('coalesce-test', work);
      expect(executions, 1);
      completer.complete(42);
      expect(await first, 42);
      expect(await second, 42);
      expect(await TaskScheduler.coalesce('coalesce-test', () async => 7), 7);
    },
  );

  test('failed coalesced work releases its key for retry', () async {
    final first = TaskScheduler.coalesce<int>('coalesce-error', () async {
      throw StateError('expected');
    });
    await expectLater(first, throwsStateError);
    expect(await TaskScheduler.coalesce('coalesce-error', () async => 9), 9);
  });

  test('serializes work for the same key even if a task fails', () async {
    final order = <int>[];
    final gate = Completer<void>();
    final first = TaskScheduler.synchronized<void>('lock-test', () async {
      order.add(1);
      await gate.future;
      throw StateError('expected');
    });
    final second = TaskScheduler.synchronized<void>('lock-test', () async {
      order.add(2);
    });
    final firstError = expectLater(first, throwsStateError);
    await Future<void>.delayed(Duration.zero);
    expect(order, [1]);
    gate.complete();
    await firstError;
    await second;
    expect(order, [1, 2]);
  });

  test(
    'pool bounds background concurrency and preserves input order',
    () async {
      MemoryScheduler.enterBackground();
      var active = 0;
      var maxActive = 0;
      final result = await TaskScheduler.runPool<int, int>([0, 1, 2, 3, 4, 5], (
        item,
      ) async {
        active++;
        if (active > maxActive) maxActive = active;
        await Future<void>.delayed(Duration(milliseconds: 3 * (6 - item)));
        active--;
        return item * 2;
      }, concurrency: 6);
      expect(maxActive, 2);
      expect(result, [0, 2, 4, 6, 8, 10]);
    },
  );

  test('memory pressure reports the actual lifecycle state', () {
    final states = <bool>[];
    var foregroundCalls = 0;
    final unregister = MemoryScheduler.register(
      onTrim: () => states.add(MemoryScheduler.inBackground),
      onForeground: () => foregroundCalls++,
    );
    addTearDown(unregister);

    MemoryScheduler.onMemoryPressure();
    MemoryScheduler.enterBackground();
    MemoryScheduler.onMemoryPressure();
    MemoryScheduler.enterForeground();
    expect(states, [false, true, true]);
    expect(foregroundCalls, 1);
  });
}
