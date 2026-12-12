import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tsacdop_fork/core/misc/helpers.dart';
import 'package:tsacdop_fork/core/service/database.dart';
import 'package:tsacdop_fork/feature/download/state/download_state.dart';
import 'package:tsacdop_fork/feature/podcast/model/podcast_brief.dart';
import 'package:tsacdop_fork/feature/settings/state/settings_backup.dart';

class FakeDownloadState implements DownloadState {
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
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('tsacdop-backup-test-');
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    helper = DBHelper();
  });

  tearDown(() async {
    await helper.flushAndClose();
    await directory.delete(recursive: true);
  });

  test(
    'encrypted settings preserve Unicode and remain readable by older decoders',
    () async {
      final file = File('${directory.path}/settings.enc');
      final backup = SettingsBackup(file, 'test-password');
      await backup.ready;
      await backup.backend.setString('label', '中文播客 🎧 café');
      await backup.save();

      final bytes = await decryptWithPassword(
        await file.readAsBytes(),
        'test-password',
      );
      expect(jsonDecode(String.fromCharCodes(bytes))['label'], '中文播客 🎧 café');
      final restored = SettingsBackup(file, 'test-password');
      await restored.ready;
      await restored.load();
      expect(restored.backend.getString('label'), '中文播客 🎧 café');
    },
  );

  test('existing encrypted settings can still be read', () async {
    final file = File('${directory.path}/legacy-settings.enc');
    final oldJson = jsonEncode({'label': 'café'});
    await file.writeAsBytes(
      await encryptWithPassword(oldJson.codeUnits, 'test-password'),
    );
    final restored = SettingsBackup(file, 'test-password');
    await restored.ready;
    await restored.load();
    expect(restored.backend.getString('label'), 'café');
  });

  test(
    'concurrent backups finish writing and restore selected tables',
    () async {
      final db = await helper.database;
      await db.insert('PlayHistory', {
        'id': 1,
        'title': 'Original',
        'enclosure_url': 'https://example.com/audio',
      });
      await db.insert('Episodes', {
        'id': 99,
        'title': 'Unrelated',
        'feed_id': 'not-in-current-podcasts',
        'enclosure_url': 'https://example.com/unrelated',
      });
      final first = File('${directory.path}/first.db');
      final second = File('${directory.path}/second.db');
      await Future.wait([
        helper.backup(first, {DatabaseCategory.history}, null),
        helper.backup(second, {DatabaseCategory.history}, null),
      ]);
      for (final file in [first, second]) {
        expect(await file.length(), greaterThan(0));
        final saved = await databaseFactoryFfi.openDatabase(
          file.path,
          options: OpenDatabaseOptions(readOnly: true),
        );
        expect((await saved.query('PlayHistory')).single['title'], 'Original');
        await saved.close();
      }
      await db.update(
        'PlayHistory',
        {'title': 'Modified'},
        where: 'id = ?',
        whereArgs: [1],
      );
      expect(
        await helper.restore(
          first,
          {DatabaseCategory.history},
          null,
          FakeDownloadState(),
        ),
        isTrue,
      );
      expect((await db.query('PlayHistory')).single['title'], 'Original');
      expect((await db.query('Episodes')).single['title'], 'Unrelated');
      expect(
        directory.listSync().whereType<Directory>().where(
          (d) => d.path.contains('tsacdop_backup_'),
        ),
        isEmpty,
      );
    },
  );

  test(
    'failed restore leaves original database intact and allows another backup',
    () async {
      final db = await helper.database;
      await db.insert('PlayHistory', {'id': 1, 'title': 'Keep me'});
      final invalid = File('${directory.path}/invalid.db');
      await invalid.writeAsString('not a sqlite database');
      expect(
        await helper.restore(
          invalid,
          {DatabaseCategory.history},
          null,
          FakeDownloadState(),
        ),
        isFalse,
      );
      expect((await db.query('PlayHistory')).single['title'], 'Keep me');
      final valid = File('${directory.path}/valid.db');
      await helper.backup(valid, {DatabaseCategory.history}, null);
      expect(await valid.length(), greaterThan(0));
    },
  );

  test('podcast restore keeps nested downloads and reports success when artwork fails', () async {
    final podcast = PodcastBrief.api(
      id: 'feed',
      title: 'Podcast',
      rssUrl: 'https://example.com/feed',
      imageUrl: '',
    );
    await helper.savePodcastLocal(podcast, false);
    final db = await helper.database;
    final nested = await Directory('${directory.path}/downloads/show')
        .create(recursive: true);
    final audio = await File('${nested.path}/episode.mp3')
        .writeAsString('audio');
    final other = await File('${directory.path}/downloads/notes.txt')
        .writeAsString('keep');
    await db.insert('Episodes', {
      'id': 1,
      'title': 'Episode',
      'enclosure_url': 'https://example.com/audio.mp3',
      'feed_id': 'feed',
      'downloaded': 'YES',
      'media_id': Uri.file(audio.path).toString(),
    });
    final file = File('${directory.path}/podcasts-backup.db');
    await helper.backup(file, {DatabaseCategory.podcasts}, null);
    await db.update(
      'Episodes',
      {'title': 'Changed'},
      where: 'id = ?',
      whereArgs: [1],
    );
    expect(
      await helper.restore(
        file,
        {DatabaseCategory.podcasts},
        null,
        FakeDownloadState(),
      ),
      isTrue,
    );
    final restored = (await db.query(
      'Episodes',
      where: 'id = ?',
      whereArgs: [1],
    )).single;
    expect(restored['title'], 'Episode');
    expect(restored['downloaded'], 'YES');
    expect(await audio.readAsString(), 'audio');
    expect(await other.readAsString(), 'keep');
  });

  test(
    'a wrong database backup password leaves existing data untouched',
    () async {
      final db = await helper.database;
      await db.insert('PlayHistory', {'id': 1, 'title': 'Saved'});
      final file = File('${directory.path}/history.enc');
      await helper.backup(file, {DatabaseCategory.history}, 'right-password');
      await db.update(
        'PlayHistory',
        {'title': 'Current'},
        where: 'id = ?',
        whereArgs: [1],
      );
      expect(
        await helper.restore(
          file,
          {DatabaseCategory.history},
          'wrong-password',
          FakeDownloadState(),
        ),
        isFalse,
      );
      expect((await db.query('PlayHistory')).single['title'], 'Current');
      expect(
        await helper.restore(
          file,
          {DatabaseCategory.history},
          'right-password',
          FakeDownloadState(),
        ),
        isTrue,
      );
      expect((await db.query('PlayHistory')).single['title'], 'Saved');
    },
  );

  test('backup refuses to overwrite the live database', () async {
    final db = await helper.database;
    await db.insert('PlayHistory', {'id': 1, 'title': 'Keep me'});
    await expectLater(
      helper.backup(File('${directory.path}/podcasts.db'), {
        DatabaseCategory.history,
      }, null),
      throwsArgumentError,
    );
    expect((await db.query('PlayHistory')).single['title'], 'Keep me');
  });

  test('rescan preserves nested downloads and unrelated files', () async {
    final db = await helper.database;
    final nested = await Directory('${directory.path}/downloads/show')
        .create(recursive: true);
    final existing = await File('${nested.path}/episode.mp3')
        .writeAsString('audio');
    final unrelated = await File('${directory.path}/downloads/notes.txt')
        .writeAsString('keep');
    final mediaIds = [
      Uri.file(existing.path).toString(),
      Uri.file('${nested.path}/missing.mp3').toString(),
      'content://media/episode/123',
      'https://example.com/external',
    ];
    for (final (index, mediaId) in mediaIds.indexed) {
      await db.insert('Episodes', {
        'id': index + 1,
        'title': 'Episode $index',
        'enclosure_url': 'https://example.com/$index',
        'downloaded': 'YES',
        'media_id': mediaId,
      });
    }
    await helper.rescanDownloads(db);
    final rows = await db.query('Episodes', orderBy: 'id');
    expect(rows[0]['downloaded'], 'YES');
    expect(rows[1]['downloaded'], 'ND');
    expect(rows[1]['media_id'], 'https://example.com/1');
    expect(rows[2]['downloaded'], 'YES');
    expect(rows[3]['downloaded'], 'YES');
    expect(await existing.exists(), isTrue);
    expect(await unrelated.readAsString(), 'keep');
  });

  test('database reset does not delete unrelated files', () async {
    final unrelated = await File('${directory.path}/notes.txt')
        .writeAsString('keep');
    final db = await helper.database;
    await db.insert('PlayHistory', {'id': 1, 'title': 'Old'});
    await helper.reset({DatabaseCategory.history}, FakeDownloadState());
    expect(await db.query('PlayHistory'), isEmpty);
    expect(await unrelated.readAsString(), 'keep');
  });

  test('history-only reset preserves unrelated episode rows', () async {
    final db = await helper.database;
    await db.insert('Episodes', {
      'id': 1,
      'title': 'Keep',
      'feed_id': 'not-in-current-podcasts',
      'enclosure_url': 'https://example.com/audio',
    });
    await helper.reset({DatabaseCategory.history}, FakeDownloadState());
    expect((await db.query('Episodes')).single['title'], 'Keep');
  });
}
