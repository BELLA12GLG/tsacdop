import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:tsacdop_fork/feature/download/state/episode_task.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_brief.dart';

EpisodeBrief episode({
  required String podcastTitle,
  required String title,
  required String url,
}) => EpisodeBrief.user(
  podcastTitle: podcastTitle,
  title: title,
  enclosureUrl: url,
  pubDate: 0,
  showNotes: '',
  enclosureDuration: 0,
  enclosureSize: 0,
  mediaId: '',
);

void main() {
  late Directory directory;
  setUp(
    () async =>
        directory = await Directory.systemTemp.createTemp('tsacdop-path-test-'),
  );
  tearDown(() async => directory.delete(recursive: true));

  test(
    'dot-only podcast titles cannot escape the download directory',
    () async {
      for (final title in ['.', '..', '  ..  ']) {
        final task = await EpisodeTask.newTask(
          episode(
            podcastTitle: title,
            title: 'Episode',
            url: 'https://example.com/audio.mp3',
          ),
          directory.path,
        );
        final actualDirectory = path.dirname(
          await task.downloadTask.filePath(),
        );
        expect(path.isWithin(directory.path, actualDirectory), isTrue);
        expect(path.basename(task.downloadTask.directory), 'podcast');
      }
    },
  );

  test(
    'long Unicode names and unusual extensions are safe filesystem segments',
    () async {
      final task = await EpisodeTask.newTask(
        episode(
          podcastTitle: List.filled(200, '播').join(),
          title: List.filled(150, '🎧').join(),
          url: 'https://example.com/audio.bad%2Fext',
        ),
        directory.path,
      );
      final folder = path.basename(task.downloadTask.directory);
      final filename = task.downloadTask.filename;
      expect(utf8.encode(folder).length, lessThanOrEqualTo(180));
      expect(utf8.encode(filename).length, lessThanOrEqualTo(200));
      expect(filename, endsWith('.mp3'));
      expect(filename.contains('\uFFFD'), isFalse);
      final actualDirectory = path.dirname(await task.downloadTask.filePath());
      expect(path.isWithin(directory.path, actualDirectory), isTrue);
      expect(await Directory(actualDirectory).exists(), isTrue);
    },
  );

  test('control characters are removed from directory names', () async {
    final task = await EpisodeTask.newTask(
      episode(
        podcastTitle: 'Show\u0000\nname',
        title: 'Episode',
        url: 'https://example.com/audio.mp3',
      ),
      directory.path,
    );
    expect(path.basename(task.downloadTask.directory), 'Show__name');
  });
}
