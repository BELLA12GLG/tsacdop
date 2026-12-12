import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/feature/player/state/audio_state.dart';

void main() {
  test('multiple listeners share one initialization and removed listeners stay removed', () async {
    final gate = Completer<void>();
    var starts = 0;
    var removedCalls = 0;
    var activeCalls = 0;
    final audio = AudioState.withInitializer(() {
      starts++;
      return gate.future;
    });
    void removed() => removedCalls++;
    void active() => activeCalls++;
    audio.addListener(removed);
    audio.addListener(active);
    audio.removeListener(removed);
    expect(starts, 1);
    gate.complete();
    await Future<void>.delayed(Duration.zero);
    expect(removedCalls, 0);
    expect(activeCalls, 1);
    audio.dispose();
    await Future<void>.delayed(Duration.zero);
  });

  test(
    'disposal before initialization completes suppresses notifications',
    () async {
      final gate = Completer<void>();
      var notifications = 0;
      final audio = AudioState.withInitializer(() => gate.future);
      audio.addListener(() => notifications++);
      audio.dispose();
      gate.complete();
      await Future<void>.delayed(Duration.zero);
      expect(notifications, 0);
    },
  );

  test(
    'an audio state can be disposed before a listener is attached',
    () async {
      final audio = AudioState();
      audio.dispose();
      await Future<void>.delayed(Duration.zero);
    },
  );

  test('disposing during startup does not access disposed state', () async {
    var notifications = 0;
    final audio = AudioState();
    audio.addListener(() => notifications++);
    audio.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(notifications, 0);
  });

  test(
    'failed initialization can be disposed without an unhandled error',
    () async {
      final audio = AudioState.withInitializer(() async {
        throw StateError('initialization failed');
      });
      audio.addListener(() {});
      await Future<void>.delayed(Duration.zero);
      audio.dispose();
      await Future<void>.delayed(Duration.zero);
    },
  );
}
