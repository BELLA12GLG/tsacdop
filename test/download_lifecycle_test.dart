import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/feature/download/state/download_state.dart';

void main() {
  test(
    'disposal during initialization suppresses later notifications',
    () async {
      final gate = Completer<void>();
      final downloads = DownloadState.withInitializer(() => gate.future);
      var notifications = 0;
      downloads.addListener(() => notifications++);
      downloads.dispose();
      gate.complete();
      await downloads.ready;
      downloads.notifyListeners();
      expect(notifications, 0);
    },
  );

  test('successful initialization notifies listeners once', () async {
    final gate = Completer<void>();
    final downloads = DownloadState.withInitializer(() => gate.future);
    var notifications = 0;
    downloads.addListener(() => notifications++);
    gate.complete();
    await downloads.ready;
    expect(notifications, 1);
    downloads.dispose();
  });

  test('failed initialization can be disposed safely', () async {
    final downloads = DownloadState.withInitializer(
      () async => throw StateError('initialization failed'),
    );
    await expectLater(downloads.ready, throwsStateError);
    downloads.dispose();
  });
}
