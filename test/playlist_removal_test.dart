import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tsacdop_fork/core/service/database.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_state.dart';
import 'package:tsacdop_fork/feature/player/model/playlist.dart';
import 'package:tsacdop_fork/feature/player/state/audio_state.dart';
import 'package:tsacdop_fork/feature/settings/state/setting_state.dart';

class FakeSettingState extends ChangeNotifier implements SettingState {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Directory directory;
  late DBHelper db;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tsacdop-playlist-test-');
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    db = DBHelper();
  });
  tearDown(() async {
    await db.flushAndClose();
    await directory.delete(recursive: true);
  });

  Future<(AudioState, EpisodeState)> prepare(WidgetTester tester) async {
    final audio = AudioState();
    final episodes = EpisodeState();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingState>.value(value: FakeSettingState()),
          ChangeNotifierProvider<EpisodeState>.value(value: episodes),
        ],
        child: Builder(
          builder: (context) {
            audio.context = context;
            return const SizedBox();
          },
        ),
      ),
    );
    return (audio, episodes);
  }

  testWidgets(
    'batch removal copies selection and completes persistence before returning',
    (tester) async {
      final (audio, episodes) = await prepare(tester);
      await tester.runAsync(() async {
        final playlist = Playlist(
          'Test',
          id: 'test',
          episodeIds: [10, 20, 30, 40, 50],
        )..cached = true;
        await db.addPlaylist(playlist);
        final selection = [3, 1, 1];
        final removal = audio.removeIndexesFromPlaylist(
          selection,
          playlist: playlist,
        );
        selection.clear();
        expect(await removal, [1, 3]);
        expect(playlist.episodeIds, [10, 30, 50]);
        final saved = (await db.getPlaylists()).singleWhere(
          (p) => p.id == 'test',
        );
        expect(saved.episodeIds, [10, 30, 50]);
      });
      episodes.dispose();
    },
  );

  testWidgets('removing absent episodes is a safe no-op', (tester) async {
    final (audio, episodes) = await prepare(tester);
    await tester.runAsync(() async {
      final playlist = Playlist('Test', id: 'test', episodeIds: [10, 20])
        ..cached = true;
      await db.addPlaylist(playlist);
      expect(await audio.removeFromPlaylist([99], playlist: playlist), isEmpty);
      expect(playlist.episodeIds, [10, 20]);
      expect(
        (await db.getPlaylists()).singleWhere((p) => p.id == 'test').episodeIds,
        [10, 20],
      );
    });
    episodes.dispose();
  });

  testWidgets('invalid indexes do not partially remove a playlist', (
    tester,
  ) async {
    final (audio, episodes) = await prepare(tester);
    await tester.runAsync(() async {
      final playlist = Playlist('Test', id: 'test', episodeIds: [10, 20, 30])
        ..cached = true;
      await db.addPlaylist(playlist);
      await expectLater(
        audio.removeIndexesFromPlaylist([1, 4], playlist: playlist),
        throwsRangeError,
      );
      expect(playlist.episodeIds, [10, 20, 30]);
      await audio.removeFromPlaylistAt(-1, playlist: playlist);
      expect(playlist.episodeIds, [10, 20]);
      expect(
        (await db.getPlaylists()).singleWhere((p) => p.id == 'test').episodeIds,
        [10, 20],
      );
    });
    episodes.dispose();
  });
}
