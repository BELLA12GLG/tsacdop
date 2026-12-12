import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tsacdop_fork/core/service/database.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_state.dart';
import 'package:tsacdop_fork/feature/group/model/podcast_group.dart';
import 'package:tsacdop_fork/feature/player/model/playlist.dart';
import 'package:tsacdop_fork/feature/podcast/model/podcast_brief.dart';
import 'package:tsacdop_fork/feature/settings/state/settings_backup.dart';
import 'package:tsacdop_fork/feature/settings/state/tsacdop_settings.dart';

class FakeSettings implements TsacdopSettings {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory directory;
  late DBHelper helper;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tsacdop-db-test-');
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    helper = DBHelper();
  });

  tearDown(() async {
    await helper.flushAndClose();
    await directory.delete(recursive: true);
  });

  PodcastBrief podcast(String id, String url) =>
      PodcastBrief.api(id: id, title: id, rssUrl: url, imageUrl: '');

  test(
    'creates the full schema before returning and migrates the history index',
    () async {
      var db = await helper.database;
      expect(await db.getVersion(), 11);
      expect(
        await db.query('Groups', where: 'id = ?', whereArgs: [homeGroupId]),
        hasLength(1),
      );
      expect(
        await db.query('Playlists', where: 'id = ?', whereArgs: [mainQueueId]),
        hasLength(1),
      );
      expect(
        await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'play_history_enclosure_url'",
        ),
        hasLength(1),
      );

      await db.execute('DROP INDEX play_history_enclosure_url');
      await db.execute('PRAGMA user_version = 10');
      await helper.flushAndClose();
      db = await helper.database;
      expect(await db.getVersion(), 11);
      expect(
        await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'play_history_enclosure_url'",
        ),
        hasLength(1),
      );
    },
  );

  test(
    'legacy playlists migrate empty and missing episode URLs safely',
    () async {
      var db = await helper.database;
      await db.insert('Episodes', {
        'id': 7,
        'title': 'Found',
        'enclosure_url': 'https://example.com/found',
      });
      await db.execute('DROP TABLE Playlist_Episode');
      await db.execute('DROP TABLE Playlists');
      await db.execute('ALTER TABLE Episodes DROP COLUMN interacted');
      await db.execute(
        'ALTER TABLE PodcastLocal ADD hide_new_mark INTEGER DEFAULT 0',
      );
      await db.execute('DROP INDEX play_history_enclosure_url');
      await db.execute('PRAGMA user_version = 9');
      await helper.flushAndClose();

      SharedPreferences.setMockInitialValues({
        'playlistsAllKey': jsonEncode({
          'playlists': [
            {
              'id': 'empty',
              'name': 'Empty',
              'isLocal': false,
              'episodeList': <String>[],
            },
            {
              'id': 'mixed',
              'name': 'Mixed',
              'isLocal': false,
              'episodeList': [
                'https://example.com/missing',
                'https://example.com/found',
              ],
            },
          ],
        }),
      });
      db = await helper.database;
      expect(await db.getVersion(), 11);
      final playlists = await helper.getPlaylists();
      expect(playlists.singleWhere((p) => p.id == 'empty').episodeIds, isEmpty);
      expect(playlists.singleWhere((p) => p.id == 'mixed').episodeIds, [7]);
    },
  );

  test(
    'group membership survives edits and deleting a group preserves podcasts',
    () async {
      const id = 'same-id';
      await helper.savePodcastLocal(
        podcast(id, 'https://example.com/feed'),
        false,
      );
      await helper.addGroup(
        PodcastGroup(
          id: id,
          name: 'Group',
          color: Colors.teal,
          podcastIds: [id],
        ),
      );
      var groups = await helper.getGroups();
      expect(groups.singleWhere((g) => g.id == id).podcastIds, [id]);

      await helper.addGroup(
        PodcastGroup(
          id: id,
          name: 'Renamed',
          color: Colors.teal,
          podcastIds: [id],
        ),
      );
      await helper.removeGroup(id);
      groups = await helper.getGroups();
      expect(groups.any((g) => g.id == id), isFalse);
      expect(
        groups.singleWhere((g) => g.id == homeGroupId).podcastIds,
        contains(id),
      );
      expect(await helper.checkPodcast('https://example.com/feed'), id);
    },
  );

  test(
    'the home group remains first after updates and cannot be deleted',
    () async {
      await helper.addGroup(PodcastGroup.create(id: 'other', name: 'Other'));
      final initialHome = (await helper.getGroups()).singleWhere(
        (g) => g.id == homeGroupId,
      );
      await helper.addGroup(initialHome.copyWith(name: 'Home'));
      expect((await helper.getGroups()).first.id, homeGroupId);
      await helper.removeGroup(homeGroupId);
      expect(
        (await helper.getGroups()).any((g) => g.id == homeGroupId),
        isTrue,
      );
    },
  );

  test('skip-end setting is stored independently from skip-start', () async {
    await helper.savePodcastLocal(
      podcast('podcast', 'https://example.com/feed'),
      false,
    );
    await helper.savePodcastProperties(['podcast'], skipSecondsStart: 12);
    await helper.savePodcastProperties(['podcast'], skipSecondsEnd: 34);
    final rows = await (await helper.database).query(
      'PodcastLocal',
      where: 'id = ?',
      whereArgs: ['podcast'],
    );
    expect(rows.single['skip_seconds'], 12);
    expect(rows.single['skip_seconds_end'], 34);
    await helper.savePodcastProperties([], skipSecondsEnd: 5);
  });

  test('new marks respect age and played requirements', () async {
    await helper.savePodcastLocal(
      podcast('podcast', 'https://example.com/feed'),
      false,
    );
    final db = await helper.database;
    for (final (index, age) in [
      const Duration(days: 1),
      const Duration(days: 4),
    ].indexed) {
      await db.insert('Episodes', {
        'id': index + 1,
        'title': 'Episode $index',
        'enclosure_url': 'https://example.com/$index',
        'feed_id': 'podcast',
        'milliseconds': DateTime.now().subtract(age).millisecondsSinceEpoch,
        'description': '',
        'number': index,
        'duration': 0,
        'enclosure_length': 0,
        'downloaded': 'ND',
        'media_id': '',
        'episode_image': '',
        'explicit': 0,
        'chapter_link': '',
        'display_version_id': index + 1,
        'is_new': 1,
      });
    }
    final settings = SettingsBackup(File('${directory.path}/unused.json'));
    await settings.ready;
    await settings.unmarkNewRequirePlayed.set(false);
    await settings.unmarkNewRequireAgeMin.set(const Duration(days: 3));
    final state = EpisodeState()..settingState = settings;
    final ids = await state.getEpisodes(podcastIds: ['podcast']);
    await state.checkUnsetNew(ids, syncing: true);
    expect(state[1].isNew, isTrue);
    expect(state[2].isNew, isFalse);
    await settings.unmarkNewWaitForSync.set(false);
    await settings.unmarkNewRequirePlayed.set(true);
    await settings.unmarkNewRequireAgeMin.set(Duration.zero);
    await state.setPlayed([1]);
    expect(state[1].isPlayed, isTrue);
    expect(state[1].isNew, isFalse);
    state.dispose();
  });

  test(
    'bulk playlist loading preserves order, duplicates, and empty lists',
    () async {
      await helper.addPlaylist(
        Playlist('First', id: 'first', episodeIds: [8, 3, 8]),
      );
      await helper.addPlaylist(Playlist('Empty', id: 'empty'));
      await helper.addPlaylist(
        Playlist('Second', id: 'second', episodeIds: [7, 6]),
      );
      final db = await helper.database;
      await db.insert('Playlist_Episode', {
        'playlist_id': null,
        'episode_id': 99,
        'idx': 0,
      });
      final playlists = await helper.getPlaylists();
      expect(playlists.singleWhere((p) => p.id == 'first').episodeIds, [
        8,
        3,
        8,
      ]);
      expect(playlists.singleWhere((p) => p.id == 'empty').episodeIds, isEmpty);
      expect(playlists.singleWhere((p) => p.id == 'second').episodeIds, [7, 6]);
    },
  );

  test('playlist replacement is atomic if an insert fails', () async {
    final original = Playlist('List', id: 'list', episodeIds: [1, 2]);
    await helper.addPlaylist(original);
    final db = await helper.database;
    await db.execute(
      '''CREATE TRIGGER reject_test_episode BEFORE INSERT ON Playlist_Episode
      WHEN NEW.episode_id = 99 BEGIN SELECT RAISE(ABORT, 'rejected'); END''',
    );
    await expectLater(
      helper.updatePlaylist(
        Playlist('Changed', id: 'list', episodeIds: [3, 99]),
      ),
      throwsA(isA<DatabaseException>()),
    );
    final loaded = (await helper.getPlaylists()).singleWhere(
      (p) => p.id == 'list',
    );
    expect(loaded.name, 'List');
    expect(loaded.episodeIds, [1, 2]);
  });

  test(
    'excluded title filters and custom arguments reach the database',
    () async {
      await helper.savePodcastLocal(
        podcast('podcast', 'https://example.com/feed'),
        false,
      );
      final db = await helper.database;
      for (final (index, title) in ['Alpha', 'Beta', 'Gamma'].indexed) {
        await db.insert('Episodes', {
          'id': index + 1,
          'title': title,
          'enclosure_url': 'https://example.com/$index',
          'feed_id': 'podcast',
          'milliseconds': index,
          'description': '',
          'number': index,
          'duration': 0,
          'enclosure_length': 0,
          'downloaded': 'ND',
          'media_id': '',
          'episode_image': '',
          'explicit': 0,
          'chapter_link': '',
          'display_version_id': index + 1,
        });
      }
      final filtered = await helper.getEpisodes(
        excludedLikeEpisodeTitles: ['Al', 'Be'],
      );
      expect(filtered.map((e) => e.title), ['Gamma']);
      expect(await helper.getEpisodes(episodeIds: []), isEmpty);
      expect(await helper.getEpisodes(episodeUrls: []), isEmpty);
      expect(await helper.getEpisodes(episodeIds: [2]), hasLength(1));
      final state = EpisodeState();
      final ids = await state.getEpisodes(
        customFilters: ['E.title = ?'],
        customArguements: ['Beta'],
      );
      expect(ids, [2]);
      state.dispose();
    },
  );

  test(
    'unknown download duration preserves existing episode metadata',
    () async {
      final db = await helper.database;
      await db.insert('Episodes', {
        'id': 42,
        'title': 'Episode',
        'enclosure_url': 'https://example.com/episode',
        'duration': 73,
      });
      await helper.setDownloaded(
        42,
        mediaId: 'file:///episode.mp3',
        size: 500,
        duration: null,
      );
      final row = (await db.query('Episodes', where: 'id = 42')).single;
      expect(row['duration'], 73);
      expect(row['enclosure_length'], 500);
      expect(row['downloaded'], 'YES');
    },
  );

  test(
    'sync persists feed metadata and hash without overwriting settings',
    () async {
      final original = podcast('podcast', 'https://example.com/feed');
      await helper.savePodcastLocal(original, false);
      await helper.savePodcastProperties(
        ['podcast'],
        skipSecondsEnd: 17,
        autoDownload: true,
      );
      final updated = original.copyWith(
        title: 'Updated',
        rssHash: 'hash',
        syncEpisodeCount: 3,
      );
      await helper.saveSyncedPodcast(updated, [], FakeSettings());
      final rows = await (await helper.database).query(
        'PodcastLocal',
        where: 'id = ?',
        whereArgs: ['podcast'],
      );
      expect(rows.single['title'], 'Updated');
      expect(rows.single['rss_hash'], 'hash');
      expect(rows.single['update_count'], 3);
      expect(rows.single['skip_seconds_end'], 17);
      expect(rows.single['auto_download'], 1);
    },
  );
}
