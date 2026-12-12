import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_brief.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_state.dart';
import 'package:tsacdop_fork/feature/player/model/playlist.dart';
import 'package:tsacdop_fork/feature/player/state/audio_state.dart';
import 'package:tsacdop_fork/feature/player/widget/playlist_page.dart';
import 'package:tsacdop_fork/feature/settings/model/theme_data.dart';
import 'package:tsacdop_fork/generated/l10n.dart';

class _Episodes extends ChangeNotifier implements EpisodeState {
  @override
  EpisodeBrief operator [](int id) => EpisodeBrief.user(
    title: 'Episode $id',
    enclosureUrl: 'https://example.com/$id.mp3',
    podcastTitle: 'Podcast',
    pubDate: 0,
    showNotes: '',
    enclosureDuration: 0,
    enclosureSize: 0,
    mediaId: '',
  ).copyWith(id: id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DelayedAudio extends ChangeNotifier implements AudioState {
  final gate = Completer<void>();
  var calls = 0;

  @override
  Future<List<int>> removeIndexesFromPlaylist(
    List<int> indices, {
    Playlist? playlist,
  }) async {
    calls++;
    await gate.future;
    for (final index in indices.reversed) {
      playlist!.episodeIds.removeAt(index);
    }
    playlist!.generation++;
    return indices;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'playlist deletion blocks repeated input and refreshes the list',
    (tester) async {
      final episodes = _Episodes();
      final audio = _DelayedAudio();
      final playlist = Playlist('Test', episodeIds: [1, 2, 2])..cached = true;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<EpisodeState>.value(value: episodes),
            ChangeNotifierProvider<AudioState>.value(value: audio),
          ],
          child: MaterialApp(
            theme: ThemeData(
              extensions: const [TsacdopTheme(TBrightness.light)],
            ),
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            home: PlaylistDetail(playlist),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Episode 2'), findsNWidgets(2));
      await tester.tap(find.text('Episode 1'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ReorderableListView>(find.byType(ReorderableListView))
            .buildDefaultDragHandles,
        isFalse,
      );
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pump();
      expect(audio.calls, 1);
      final deleteButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.delete_outline_rounded),
          matching: find.byType(IconButton),
        ),
      );
      expect(deleteButton.onPressed, isNull);
      await tester.tap(find.text('Episode 2').first, warnIfMissed: false);
      expect(audio.calls, 1);

      audio.gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Episode 1'), findsNothing);
      expect(find.text('Episode 2'), findsNWidgets(2));
      expect(playlist.episodeIds, [2, 2]);
      await tester.pumpWidget(const SizedBox.shrink());
      episodes.dispose();
      audio.dispose();
    },
  );
}
