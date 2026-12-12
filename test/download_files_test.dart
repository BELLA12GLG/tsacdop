import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/feature/download/state/download_files.dart';

void main() {
  late Directory directory;
  late File file;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('download-files-test-');
    file = await File('${directory.path}/episode.mp3').writeAsString('audio');
  });
  tearDown(() async => directory.delete(recursive: true));

  test('failed duration probe still saves the completed file', () async {
    final calls = <String>[];
    Object? probeError;
    await finalizeDownloadedFile(
      file: file,
      probeDuration: (_) async => throw StateError('unsupported audio'),
      onProbeError: (error, _) => probeError = error,
      persist: (uri, size, duration) async {
        calls.add('persist');
        expect(uri, file.uri);
        expect(size, 5);
        expect(duration, isNull);
      },
      removeTask: () async => calls.add('remove'),
    );
    expect(probeError, isA<StateError>());
    expect(calls, ['persist', 'remove']);
  });

  test('a failed save retains the task record for recovery', () async {
    var removed = false;
    await expectLater(
      finalizeDownloadedFile(
        file: file,
        probeDuration: (_) async => const Duration(seconds: 7),
        persist: (_, _, _) async => throw StateError('database error'),
        removeTask: () async => removed = true,
      ),
      throwsStateError,
    );
    expect(removed, isFalse);
    expect(await file.exists(), isTrue);
  });

  test('a missing completed file does not remove the task record', () async {
    await file.delete();
    var removed = false;
    await expectLater(
      finalizeDownloadedFile(
        file: file,
        probeDuration: (_) async => null,
        persist: (_, _, _) async {},
        removeTask: () async => removed = true,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(removed, isFalse);
  });

  test('deletes a file before clearing its downloaded status', () async {
    var unmarked = false;
    await deleteDownloadedFile(
      mediaId: file.uri.toString(),
      unmark: () async {
        expect(await file.exists(), isFalse);
        unmarked = true;
      },
    );
    expect(unmarked, isTrue);
    // Deleting an already missing file remains idempotent.
    await deleteDownloadedFile(
      mediaId: file.uri.toString(),
      unmark: () async {},
    );
  });

  test('unsupported URIs and failed deletion keep the saved state', () async {
    var unmarked = false;
    Future<void> unmark() async => unmarked = true;
    await expectLater(
      deleteDownloadedFile(
        mediaId: 'content://storage/episode',
        unmark: unmark,
      ),
      throwsUnsupportedError,
    );
    await expectLater(
      deleteDownloadedFile(mediaId: directory.uri.toString(), unmark: unmark),
      throwsA(isA<FileSystemException>()),
    );
    expect(unmarked, isFalse);
  });
}
