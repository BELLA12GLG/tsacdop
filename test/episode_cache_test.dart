import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_brief.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_state.dart';
import 'package:tsacdop_fork/feature/group/model/podcast_group.dart';
import 'package:tsacdop_fork/feature/player/model/playlist.dart';
import 'package:tsacdop_fork/feature/podcast/model/podcast_brief.dart';

void main() {
  test('temporary search episodes survive playlist caching', () async {
    final state = EpisodeState();
    final episode = EpisodeBrief.user(
      title: 'Temporary',
      podcastTitle: 'Search result',
      enclosureUrl: 'https://example.com/episode.mp3',
      pubDate: 0,
      showNotes: '',
      enclosureDuration: 0,
      enclosureSize: 0,
      mediaId: '',
    );
    final ids = state.addRemoteEpisodes([episode]);
    final playlist = Playlist('Temporary', episodeIds: ids.toList());
    await playlist.cachePlaylist(state);
    expect(playlist.episodeIds, ids);
    expect(state[ids.single].title, 'Temporary');
    state.dispose();
  });

  test('empty and mismatched groups never select all podcasts', () {
    List<String>? filter(String group, String podcast, List<String> members) =>
        podcastIdsForConfiguration(
          groupId: group,
          podcastId: podcast,
          groupPodcastIds: members,
        );
    expect(filter(allGroupId, podcastAllId, []), isNull);
    expect(filter('empty', podcastAllId, []), isEmpty);
    expect(filter('group', 'outside', ['inside']), isEmpty);
    expect(filter('group', 'inside', ['inside']), ['inside']);
    expect(filter('group', podcastAllId, ['inside']), ['inside']);
    expect(filter(allGroupId, 'any', []), ['any']);
  });

  test('playlist collision policies preserve ordering and duplicates', () {
    final keep = Playlist('Keep', episodeIds: [1, 2, 2, 3]);
    final keepIncoming = [2, 4, 4];
    keep.addEpisodes(
      keepIncoming,
      keep.length,
      ifExists: EpisodeCollision.keepExisting,
    );
    expect(keep.episodeIds, [1, 2, 2, 3, 4, 4]);
    expect(keepIncoming, [4, 4]);

    final replace = Playlist('Replace', episodeIds: [1, 2, 2, 3]);
    replace.addEpisodes(
      [2, 4, 2],
      replace.length,
      ifExists: EpisodeCollision.replace,
    );
    expect(replace.episodeIds, [1, 3, 2, 4, 2]);
  });
}
