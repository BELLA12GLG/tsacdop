import 'dart:convert';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

const String _appVersion = '0.10.3';
import '../../episode/state/episode_brief.dart';
import '../../podcast/model/podcast_brief.dart';
import 'search_controller.dart';

typedef AddPodcasts = void Function(Iterable<PodcastBrief> feedUrls);
typedef AddEpisodes = void Function(Iterable<EpisodeBrief> episodes);
typedef QueryApi =
    Future<void> Function(
      String query,
      AddPodcasts addFeeds,
      AddEpisodes addEpisodes,
    );

enum SearchApi {
  podcastIndex(
    name: "PodcastIndex",
    queryApi: _podcastIndexQuery,
    serial: "podcastIndex",
  ),
  itunes(name: "iTunes", queryApi: _itunesQuery, serial: "itunes");

  const SearchApi({
    required this.name,
    required this.queryApi,
    this.bespokeIcon,
    required this.serial,
  });

  factory SearchApi.fromSerial(String serial) => switch (serial) {
    "podcastIndex" => podcastIndex,
    "itunes" => itunes,
    _ => itunes,
  };

  final String name;
  final QueryApi queryApi;
  final Widget? bespokeIcon;
  final String serial;
  Widget get icon => bespokeIcon ?? Text(name.substring(0, 1));
}

Future<void> _podcastIndexQuery(
  String query,
  AddPodcasts addPodcasts,
  AddEpisodes addEpisodes,
) async {
  const path = "https://api.podcastindex.org/search";
  try {
    final dio = Dio(
      BaseOptions(
        connectTimeout: Duration(seconds: 15),
        receiveTimeout: Duration(seconds: 30),
      ),
    );
    final response = await dio.get(
      path,
      queryParameters: {"term": query},
      options: Options(
        responseType: ResponseType.json,
        headers: {"User-Agent": "Tsacdop-Fork/$_appVersion"},
      ),
    );
    final List results = response.data['results'] ?? [];
    final podcasts = results
        .map(
          (result) => switch (result['feedUrl']) {
            String rssUrl when rssUrl.isNotEmpty => PodcastBrief.api(
              title: (result['collectionName'] as String?) ?? '',
              rssUrl: rssUrl,
              imageUrl: (result['artworkUrl100'] as String?) ?? '',
            ),
            _ => null,
          },
        )
        .nonNulls
        .toList();
    // for (var i = 0; i < podcasts.length; i++) {
    //   podcasts[i] = await podcasts[i].withColorFromImage();
    // }
    addPodcasts(podcasts);
  } catch (e) {
    developer.log(e.toString());
  }
}

Future<void> _itunesQuery(
  String query,
  AddPodcasts addPodcasts,
  AddEpisodes addEpisodes,
) async {
  const path = "https://itunes.apple.com/search";
  try {
    final dio = Dio(
      BaseOptions(
        connectTimeout: Duration(seconds: 15),
        receiveTimeout: Duration(seconds: 30),
      ),
    );
    final response = await dio.get<String>(
      path,
      queryParameters: {
        "term": query,
        "media": "podcast",
      },
      options: Options(
        responseType: ResponseType.plain,
        headers: {"User-Agent": "Tsacdop-Fork/$_appVersion"},
      ),
    );
    // Itunes adds 3 newlines before the json to confuse Dio.
    final responseJson = json.decode(response.data!);
    final List results = responseJson['results'];
    final podcasts = results
        .map(
          (result) => switch (result['feedUrl']) {
            String rssUrl => PodcastBrief.api(
              title: result['collectionName'] as String,
              rssUrl: rssUrl,
              imageUrl: result['artworkUrl100'] as String,
            ),
            _ => null,
          },
        )
        .nonNulls
        .toList();
    // for (var i = 0; i < podcasts.length; i++) {
    //   podcasts[i] = await podcasts[i].withColorFromImage();
    // }
    addPodcasts(podcasts);
  } catch (e) {
    developer.log(e.toString());
  }
}

class ApiSearch extends RemoteSearch {
  SearchApi _searchApi;

  SearchApi get searchApi => _searchApi;
  set searchApi(SearchApi api) {
    _searchApi = api;
    notifyListeners();
  }

  ApiSearch(
    super.pState,
    super.eState, [
    SearchApi searchApi = SearchApi.itunes,
  ]) : _searchApi = searchApi;

  @override
  Future<void> preparePodcastEpisodes(String podcastId) async {}

  @override
  Future<void> newQuery(String query) => _searchApi.queryApi(
    query,
    (podcasts) => addFeeds(podcasts.map((podcast) => podcast.rssUrl)),
    addEpisodes,
  );
}
