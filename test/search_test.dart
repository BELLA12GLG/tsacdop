import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_state.dart';
import 'package:tsacdop_fork/feature/podcast/model/podcast_brief.dart';
import 'package:tsacdop_fork/feature/podcast/state/podcast_state.dart';
import 'package:tsacdop_fork/feature/search/state/search_api.dart';

class FakePodcastState implements PodcastState {
  final calls = <String>[];
  final removed = <String>[];
  Completer<(String, List<int>)?>? pending;

  @override
  Future<(String, List<int>)?> addPodcastByUrl(String url) {
    calls.add(url);
    return pending?.future ?? Future.value((url, <int>[]));
  }

  @override
  void removeRemotePodcast(String id) => removed.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeEpisodeState implements EpisodeState {
  final removed = <int>[];

  @override
  void removeRemoteEpisodes(List<int> ids) => removed.addAll(ids);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeApi extends SearchApi {
  FakeApi()
    : super(serial: 'test', name: 'test', endpoint: 'https://example.com');
  final responses = <String, Completer<List<PodcastBrief>>>{};

  @override
  Future<List<PodcastBrief>> fetchPodcasts(String query) =>
      responses.putIfAbsent(query, Completer<List<PodcastBrief>>.new).future;
}

PodcastBrief feed(String url) =>
    PodcastBrief.api(title: url, rssUrl: url, imageUrl: '');

void main() {
  test('provider equality includes extra query parameters', () {
    const first = SearchApi(
      serial: 'a',
      name: 'A',
      endpoint: 'https://example.com',
      extraParams: {'limit': '10'},
    );
    const same = SearchApi(
      serial: 'a',
      name: 'A',
      endpoint: 'https://example.com',
      extraParams: {'limit': '10'},
    );
    const changed = SearchApi(
      serial: 'a',
      name: 'A',
      endpoint: 'https://example.com',
      extraParams: {'limit': '20'},
    );
    expect(first, same);
    expect(first.hashCode, same.hashCode);
    expect(first, isNot(changed));
  });

  test('result limit is applied after invalid results are discarded', () {
    const api = SearchApi(
      serial: 'a',
      name: 'A',
      endpoint: 'https://example.com',
    );
    final response = jsonEncode({
      'results': [
        {'title': 'invalid'},
        for (var i = 0; i < 30; i++)
          {'title': '$i', 'feedUrl': 'https://example.com/$i'},
      ],
    });
    expect(api.parseResponse(response), hasLength(25));
  });

  test('late API results from a cleared query are ignored', () async {
    final podcasts = FakePodcastState();
    final episodes = FakeEpisodeState();
    final api = FakeApi();
    final search = ApiSearch(podcasts, episodes, api);
    addTearDown(search.dispose);

    final old = search.newQuery('old');
    search.clear();
    final current = search.newQuery('new');
    api.responses['new']!.complete([feed('https://example.com/new')]);
    await current;
    api.responses['old']!.complete([feed('https://example.com/old')]);
    await old;

    expect(podcasts.calls, ['https://example.com/new']);
    expect(search.podcastIds, ['https://example.com/new']);
  });

  test(
    'duplicate in-flight feeds are fetched once and stale results cleaned',
    () async {
      final podcasts = FakePodcastState()
        ..pending = Completer<(String, List<int>)?>();
      final episodes = FakeEpisodeState();
      final search = ApiSearch(podcasts, episodes);
      addTearDown(search.dispose);

      final first = search.tryAddFeed('https://example.com/feed');
      expect(await search.tryAddFeed('https://example.com/feed'), isFalse);
      expect(podcasts.calls, hasLength(1));
      search.clear();
      podcasts.pending!.complete(('remote-id', [1, 2]));
      expect(await first, isFalse);
      expect(podcasts.removed, ['remote-id']);
      expect(episodes.removed, [1, 2]);
      expect(search.podcastIds, isEmpty);
      expect(search.maxPodcastCount, 0);
    },
  );
}
