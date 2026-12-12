import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/feature/download/state/download_cleanup.dart';

typedef Candidate = ({int id, int bytes});

List<Candidate> plan({
  required List<Candidate> scheduled,
  required List<Candidate> oldest,
  required int total,
  required int limit,
}) => selectAdditionalDownloads<Candidate, int>(
  alreadySelected: scheduled,
  oldestFirst: oldest,
  totalBytes: total,
  limitBytes: limit,
  idOf: (item) => item.id,
  sizeOf: (item) => item.bytes,
);

void main() {
  test(
    'directory sizing counts nested files without following links',
    () async {
      final temp = await Directory.systemTemp.createTemp('tsacdop-size-test-');
      try {
        final root = await Directory('${temp.path}/downloads/nested')
            .create(recursive: true);
        final downloads = root.parent;
        await File('${downloads.path}/a').writeAsString('abc');
        await File('${root.path}/b').writeAsString('12345');
        final outside = await File('${temp.path}/outside')
            .writeAsString('do not count');
        if (!Platform.isWindows) {
          await Link('${downloads.path}/link').create(outside.path);
        }
        expect(await directoryFileSize(downloads), 8);
      } finally {
        await temp.delete(recursive: true);
      }
    },
  );

  test(
    'size limit does not delete extra files when other rules free enough',
    () {
      final result = plan(
        scheduled: [(id: 2, bytes: 100)],
        oldest: [(id: 1, bytes: 20), (id: 2, bytes: 100)],
        total: 120,
        limit: 100,
      );
      expect(result, isEmpty);
    },
  );

  test('only selects enough remaining files, oldest first', () {
    final result = plan(
      scheduled: [(id: 3, bytes: 20)],
      oldest: [
        (id: 1, bytes: 10),
        (id: 3, bytes: 20),
        (id: 2, bytes: 40),
        (id: 4, bytes: 90),
      ],
      total: 160,
      limit: 100,
    );
    expect(result.map((item) => item.id), [1, 2]);
  });

  test('ignores duplicate and unknown-size entries and a disabled limit', () {
    final candidates = [
      (id: 1, bytes: 0),
      (id: 2, bytes: 30),
      (id: 2, bytes: 30),
      (id: 3, bytes: 50),
    ];
    expect(
      plan(
        scheduled: [],
        oldest: candidates,
        total: 130,
        limit: 100,
      ).map((item) => item.id),
      [2],
    );
    expect(
      plan(scheduled: [], oldest: candidates, total: 130, limit: 0),
      isEmpty,
    );
  });
}
