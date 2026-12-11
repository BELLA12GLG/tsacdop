import 'dart:convert';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/service/task_scheduler.dart';
import '../../episode/state/episode_brief.dart';
import '../../podcast/model/podcast_brief.dart';
import 'search_controller.dart';

const String _appVersion = '0.10.4';

typedef AddPodcasts = void Function(Iterable<PodcastBrief> feedUrls);
typedef AddEpisodes = void Function(Iterable<EpisodeBrief> episodes);

class SearchApi {
  static const int maxProviders = 5;

  static const SearchApi podcastIndex = SearchApi(
    serial: 'podcastIndex',
    name: 'PodcastIndex',
    endpoint: 'https://api.podcastindex.org/search',
    queryParam: 'term',
  );

  static const SearchApi itunes = SearchApi(
    serial: 'itunes',
    name: 'iTunes',
    endpoint: 'https://itunes.apple.com/search',
    queryParam: 'term',
    extraParams: {'media': 'podcast', 'limit': '25'},
  );

  static const List<SearchApi> defaults = [podcastIndex, itunes];
  static List<SearchApi> get values => defaults;

  const SearchApi({
    required this.serial,
    required this.name,
    required this.endpoint,
    this.queryParam = 'term',
    this.extraParams = const {},
  });

  final String serial;
  final String name;
  final String endpoint;
  final String queryParam;
  final Map<String, String> extraParams;

  Widget get icon => Text(name.isNotEmpty ? name.substring(0, 1) : '?');

  SearchApi copyWith({
    String? serial,
    String? name,
    String? endpoint,
    String? queryParam,
    Map<String, String>? extraParams,
  }) => SearchApi(
    serial: serial ?? this.serial,
    name: name ?? this.name,
    endpoint: endpoint ?? this.endpoint,
    queryParam: queryParam ?? this.queryParam,
    extraParams: extraParams ?? this.extraParams,
  );

  String toSerial() => json.encode({
    'serial': serial,
    'name': name,
    'endpoint': endpoint,
    'queryParam': queryParam,
    if (extraParams.isNotEmpty) 'extraParams': extraParams,
  });

  factory SearchApi.fromSerial(String raw) {
    if (raw == 'podcastIndex') return podcastIndex;
    if (raw == 'itunes') return itunes;
    try {
      final map = json.decode(raw);
      if (map is Map<String, dynamic>) {
        final serial = (map['serial'] as String?)?.trim() ?? '';
        final name = (map['name'] as String?)?.trim() ?? '';
        final endpoint = (map['endpoint'] as String?)?.trim() ?? '';
        if (serial.isNotEmpty && name.isNotEmpty && endpoint.isNotEmpty) {
          final extra = <String, String>{};
          if (map['extraParams'] is Map) {
            (map['extraParams'] as Map).forEach((k, v) {
              if (k != null && v != null) extra[k.toString()] = v.toString();
            });
          }
          return SearchApi(
            serial: serial,
            name: name,
            endpoint: endpoint,
            queryParam: (map['queryParam'] as String?)?.trim().isNotEmpty == true
                ? (map['queryParam'] as String).trim()
                : 'term',
            extraParams: extra,
          );
        }
      }
    } catch (_) {}
    return itunes;
  }

  Future<void> queryApi(
    String query,
    AddPodcasts addPodcasts,
    AddEpisodes addEpisodes,
  ) async {
    try {
      final hasPlaceholder = endpoint.contains('{query}');
      final url = hasPlaceholder
          ? endpoint.replaceAll('{query}', Uri.encodeQueryComponent(query))
          : endpoint;
      final params = hasPlaceholder
          ? null
          : <String, dynamic>{queryParam: query, ...extraParams};

      final response = await TaskScheduler.http.get<String>(
        url,
        queryParameters: params,
        options: Options(
          responseType: ResponseType.plain,
          headers: {'User-Agent': 'Tsacdop-Fork/$_appVersion'},
        ),
      );
      final raw = response.data;
      if (raw == null || raw.trim().isEmpty) {
        addPodcasts(const []);
        return;
      }
      final decoded = json.decode(raw);
      final List results = decoded is Map<String, dynamic>
          ? ((decoded['results'] as List?) ??
              (decoded['feeds'] as List?) ??
              const [])
          : (decoded is List ? decoded : const []);

      final podcasts = results
          .take(25)
          .map((item) {
            if (item is! Map) return null;
            final rssUrl = (item['feedUrl'] ?? item['url']) as String?;
            if (rssUrl == null || rssUrl.isEmpty) return null;
            return PodcastBrief.api(
              title: (item['collectionName'] ?? item['title']) as String? ?? '',
              rssUrl: rssUrl,
              imageUrl:
                  (item['artworkUrl100'] ??
                          item['image'] ??
                          item['artwork'])
                      as String? ??
                  '',
            );
          })
          .nonNulls
          .toList();
      addPodcasts(podcasts);
    } catch (e) {
      developer.log('SearchApi($name) error: $e');
      addPodcasts(const []);
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchApi &&
          serial == other.serial &&
          name == other.name &&
          endpoint == other.endpoint &&
          queryParam == other.queryParam;

  @override
  int get hashCode => Object.hash(serial, name, endpoint, queryParam);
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
    (feeds) => addFeeds(feeds.map((e) => e.rssUrl)),
    (episodes) => addEpisodes(episodes),
  );
}
