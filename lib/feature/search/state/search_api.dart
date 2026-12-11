import 'dart:convert';
import 'dart:developer' as developer;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:material_ui/material_ui.dart';

import '../../../core/service/task_scheduler.dart';
import '../../episode/state/episode_brief.dart';
import '../../podcast/model/podcast_brief.dart';
import 'search_controller.dart';

const String _appVersion = '0.10.4';

typedef AddPodcasts = void Function(Iterable<PodcastBrief> feedUrls);
typedef AddEpisodes = void Function(Iterable<EpisodeBrief> episodes);

enum SearchAuthType {
  none('无认证'),
  podcastIndex('PodcastIndex (Key + Secret SHA-1)'),
  bearer('Bearer Token'),
  customHeader('自定义 Header');

  const SearchAuthType(this.label);
  final String label;

  static SearchAuthType fromName(String? name) => SearchAuthType.values
      .firstWhere((e) => e.name == name, orElse: () => SearchAuthType.none);
}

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
    resultsPath: 'results',
    titleField: 'collectionName',
    feedUrlField: 'feedUrl',
    imageField: 'artworkUrl100',
  );

  static const List<SearchApi> defaults = [podcastIndex, itunes];
  static List<SearchApi> get values => defaults;

  const SearchApi({
    required this.serial,
    required this.name,
    required this.endpoint,
    this.queryParam = 'term',
    this.extraParams = const {},
    this.authType = SearchAuthType.none,
    this.authKey = '',
    this.authSecret = '',
    this.authHeaderName = '',
    this.resultsPath = '',
    this.titleField = '',
    this.feedUrlField = '',
    this.imageField = '',
  });

  final String serial;
  final String name;
  final String endpoint;
  final String queryParam;
  final Map<String, String> extraParams;
  final SearchAuthType authType;
  final String authKey;
  final String authSecret;
  final String authHeaderName;
  final String resultsPath;
  final String titleField;
  final String feedUrlField;
  final String imageField;

  Widget get icon => Text(name.isNotEmpty ? name.substring(0, 1) : '?');

  String toSerial() => json.encode({
    'serial': serial,
    'name': name,
    'endpoint': endpoint,
    'queryParam': queryParam,
    if (extraParams.isNotEmpty) 'extraParams': extraParams,
    if (authType != SearchAuthType.none) 'authType': authType.name,
    if (authKey.isNotEmpty) 'authKey': authKey,
    if (authSecret.isNotEmpty) 'authSecret': authSecret,
    if (authHeaderName.isNotEmpty) 'authHeaderName': authHeaderName,
    if (resultsPath.isNotEmpty) 'resultsPath': resultsPath,
    if (titleField.isNotEmpty) 'titleField': titleField,
    if (feedUrlField.isNotEmpty) 'feedUrlField': feedUrlField,
    if (imageField.isNotEmpty) 'imageField': imageField,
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
            queryParam:
                (map['queryParam'] as String?)?.trim().isNotEmpty == true
                ? (map['queryParam'] as String).trim()
                : 'term',
            extraParams: extra,
            authType: SearchAuthType.fromName(map['authType'] as String?),
            authKey: (map['authKey'] as String?) ?? '',
            authSecret: (map['authSecret'] as String?) ?? '',
            authHeaderName: (map['authHeaderName'] as String?) ?? '',
            resultsPath: (map['resultsPath'] as String?)?.trim() ?? '',
            titleField: (map['titleField'] as String?)?.trim() ?? '',
            feedUrlField: (map['feedUrlField'] as String?)?.trim() ?? '',
            imageField: (map['imageField'] as String?)?.trim() ?? '',
          );
        }
      }
    } catch (_) {}
    return itunes;
  }

  Map<String, String> _buildHeaders() {
    final headers = <String, String>{'User-Agent': 'Tsacdop-Fork/$_appVersion'};
    switch (authType) {
      case SearchAuthType.none:
        break;
      case SearchAuthType.podcastIndex:
        if (authKey.isNotEmpty && authSecret.isNotEmpty) {
          final unixTime =
              (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000)
                  .toString();
          final authHash = sha1
              .convert(utf8.encode('$authKey$authSecret$unixTime'))
              .toString();
          headers['X-Auth-Date'] = unixTime;
          headers['X-Auth-Key'] = authKey;
          headers['Authorization'] = authHash;
        }
      case SearchAuthType.bearer:
        if (authKey.isNotEmpty) {
          headers['Authorization'] = 'Bearer $authKey';
        }
      case SearchAuthType.customHeader:
        if (authHeaderName.isNotEmpty && authKey.isNotEmpty) {
          headers[authHeaderName] = authKey;
        }
    }
    return headers;
  }

  dynamic _extractByPath(dynamic root, String path) {
    if (path.isEmpty) return null;
    dynamic cur = root;
    for (final segment in path.split('.')) {
      if (cur is Map && cur.containsKey(segment)) {
        cur = cur[segment];
      } else {
        return null;
      }
    }
    return cur;
  }

  List<PodcastBrief> parseResponse(String raw) {
    if (raw.trim().isEmpty) return const [];
    final decoded = json.decode(raw);
    dynamic listNode = _extractByPath(decoded, resultsPath);
    listNode ??= decoded is Map
        ? (decoded['results'] ?? decoded['feeds'] ?? decoded['data'])
        : decoded;
    if (listNode is! List) return const [];

    return listNode
        .map((item) {
          if (item is! Map) return null;
          final rssUrl =
              (feedUrlField.isNotEmpty ? item[feedUrlField] : null) ??
              item['feedUrl'] ??
              item['url'] ??
              item['rss'] ??
              item['xmlURL'];
          if (rssUrl is! String || rssUrl.isEmpty) return null;
          final title =
              (titleField.isNotEmpty ? item[titleField] : null) ??
              item['collectionName'] ??
              item['title'] ??
              item['title_original'];
          final image =
              (imageField.isNotEmpty ? item[imageField] : null) ??
              item['artworkUrl100'] ??
              item['image'] ??
              item['artwork'] ??
              item['imgURL'];
          return PodcastBrief.api(
            title: title?.toString() ?? '',
            rssUrl: rssUrl,
            imageUrl: image?.toString() ?? '',
          );
        })
        .nonNulls
        .take(25)
        .toList();
  }

  Future<List<PodcastBrief>> fetchPodcasts(String query) async {
    final hasPlaceholder = endpoint.contains('{query}');
    final url = hasPlaceholder
        ? endpoint.replaceAll('{query}', Uri.encodeQueryComponent(query))
        : endpoint;
    final params = hasPlaceholder
        ? (extraParams.isEmpty ? null : Map<String, dynamic>.from(extraParams))
        : <String, dynamic>{queryParam: query, ...extraParams};

    final response = await TaskScheduler.http.get<String>(
      url,
      queryParameters: params,
      options: Options(
        responseType: ResponseType.plain,
        headers: _buildHeaders(),
      ),
    );
    return parseResponse(response.data ?? '');
  }

  Future<void> queryApi(
    String query,
    AddPodcasts addPodcasts,
    AddEpisodes addEpisodes,
  ) async {
    try {
      addPodcasts(await fetchPodcasts(query));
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
          queryParam == other.queryParam &&
          mapEquals(extraParams, other.extraParams) &&
          authType == other.authType &&
          authKey == other.authKey &&
          authSecret == other.authSecret &&
          authHeaderName == other.authHeaderName &&
          resultsPath == other.resultsPath &&
          titleField == other.titleField &&
          feedUrlField == other.feedUrlField &&
          imageField == other.imageField;

  @override
  int get hashCode => Object.hash(
    serial,
    name,
    endpoint,
    queryParam,
    Object.hashAllUnordered(
      extraParams.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    authType,
    authKey,
    authSecret,
    authHeaderName,
    resultsPath,
    titleField,
    feedUrlField,
    imageField,
  );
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
  Future<void> newQuery(String query) async {
    final generation = searchGeneration;
    try {
      final feeds = await _searchApi.fetchPodcasts(query);
      if (generation == searchGeneration) {
        await addFeeds(feeds.map((e) => e.rssUrl));
      }
    } catch (error, stackTrace) {
      developer.log(
        'SearchApi($searchApi) error',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
