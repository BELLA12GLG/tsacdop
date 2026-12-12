import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:developer' as dev;
import 'dart:io';
import 'dart:isolate';

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:webfeed/webfeed.dart';

import '../../../core/service/database.dart';
import '../../../core/service/task_scheduler.dart';
import '../widget/opml_helper.dart';
import '../../episode/state/episode_brief.dart';

import 'package:image/image.dart' as img;

import 'fireside_data.dart';
import '../model/podcast_brief.dart';
import '../../group/model/podcast_group.dart';
import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/helpers.dart';
import '../../download/state/download_state.dart';
import '../../episode/state/episode_state.dart';
import '../../settings/state/setting_state.dart';
import '../../settings/state/tsacdop_settings.dart';

const deletedPodcastId = "46e48103-06c7-4fe1-a0b1-68aa7205b7f0";

Future<String> downloadPodcastImage(PodcastBrief podcast) async {
  final dir = await getApplicationDocumentsDirectory();
  var imageResponse = await TaskScheduler.http.get<List<int>>(
    podcast.imageUrl,
    options: Options(
      responseType: ResponseType.bytes,
      receiveTimeout: Duration(seconds: 90),
    ),
  );
  final rawBytes = Uint8List.fromList(imageResponse.data!);
  final pngBytes = await Isolate.run(() {
    final image = img.decodeImage(rawBytes)!;
    final thumbnail = img.copyResize(image, width: 300);
    return img.encodePng(thumbnail);
  });
  final imagePath = "${dir.path}/${podcast.id}.png";
  await File(imagePath).writeAsBytes(pngBytes);
  return imagePath;
}

/// Global class to manage [PodcastBrief] field updates.
class PodcastState extends ChangeNotifier {
  final Directory documents;
  final rootIsolateToken = ServicesBinding.rootIsolateToken!;

  /// Wait for ready after construction.
  PodcastState(this.documents) {
    BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
    ready = _loadGroups();
  }

  /// Load groups
  Future<void> _loadGroups() async {
    final groups = await _dbHelper.getGroups();
    for (var group in groups) {
      _groupMap[group.id] = group;
    }
    await cacheAllPodcasts();
  }

  late Future<void> ready;

  final DBHelper _dbHelper = DBHelper();

  late SettingState _settingState;
  late EpisodeState _episodeState;
  late DownloadState _downloadState;
  DownloadState? _backgroundDownloadState;
  DownloadState get _downloader => background
      ? (_backgroundDownloadState ??= DownloadState())
      : _downloadState;
  bool _background = true;
  set context(BuildContext context) {
    _settingState = context.settingState;
    _episodeState = context.episodeState;
    _downloadState = context.downloadState;
    _background = false;
  }

  bool get background => _background;

  /// podcast id : PodcastBrief
  final Map<String, PodcastBrief> _podcastMap = {};

  /// podcast id : PodcastBrief
  final Map<String, PodcastBrief> _remotePodcastMap = {};

  /// Set of deleted podcast ids.
  final Set<String> deletedIds = {};

  /// Convenience operator getting the [PodcastBrief] of a podcast.
  PodcastBrief operator [](String id) =>
      _podcastMap[id] ??
      _remotePodcastMap[id] ??
      (deletedIds.contains(id) ? _podcastMap[id]! : _podcastMap[id]!);

  /// Number of cached local podcasts.
  int get podcastCount => _podcastMap.length;

  /// Flips to indicate some podcast property changed.
  bool podcastChange = false; // TODO: This doesn't update on sync'n stuff

  /// group id : PodcastGroup
  final Map<String, PodcastGroup> _groupMap = {};

  /// Gets the list of groupIds
  List<String> get groupIds => _groupMap.keys.toList();

  /// Gets the group with id [id]
  PodcastGroup getGroupById(String id) => _groupMap[id]!;

  /// Flips to indicate some group property changed.
  bool groupsChange = false;

  /// Ids changed in last update
  Set<String> changedIds = {};

  late OpmlProgress _opmlProgress = OpmlProgress(_setOpmlProgress, done: true);
  OpmlProgress get opmlProgress => _opmlProgress;
  void _setOpmlProgress(OpmlProgress progress) {
    _opmlProgress = progress;
    notifyListeners();
  }

  /// Ensures that all podcasts are cached.
  Future<void> cacheAllPodcasts() async {
    await getPodcasts();
  }

  Future<void> _cachePodcast(String podcastId) =>
      getPodcasts(podcastIds: [podcastId]);

  /// Queries the database with the provided options and returns found podcasts.
  /// Filters are tri-state (null - no filter, true - only, false - exclude)
  Future<List<String>> getPodcasts({
    List<String>? groupIds,
    List<String>? podcastIds,
    List<String>? rssUrls,
    bool? filterAutoUpdate,
  }) async {
    List<PodcastBrief> podcasts = await _dbHelper.getPodcasts(
      groupIds: groupIds,
      podcastIds: podcastIds,
      rssUrls: rssUrls,
      filterNoAutoSync: filterAutoUpdate,
    );
    for (var podcast in podcasts) {
      _podcastMap[podcast.id] = podcast;
    }
    return podcasts.map((pod) => pod.id).toList();
  }

  /// Returns the id of the podcast with given url, if it exists in cache.
  String? checkPodcast(String url) => _podcastMap.entries
      .where((entry) => entry.value.rssUrl == url)
      .firstOrNull
      ?.key;

  /// Wheter a podcast with the given id exists in cache.
  bool podcastExists(String id) =>
      id == podcastAllId || _podcastMap.containsKey(id);

  /// Wheter a group with the given id exists in cache.
  bool groupExists(String id) => id == allGroupId || _groupMap.containsKey(id);

  /// Unsubscibes from podcast and deletes local data. Safe to call from the background.
  Future<void> unsubscribePodcast(String podcastId) async {
    final eState = background ? EpisodeState() : _episodeState;

    for (var groupId in _groupMap.keys) {
      _groupMap[groupId]!.removeFromGroup(podcastId);
      await _dbHelper.removePodcastFromGroup(
        podcastId: podcastId,
        groupId: groupId,
      );
    }
    groupsChange = !groupsChange;

    final podcastEpisodeIds = await eState.getEpisodes(podcastIds: [podcastId]);
    await eState.deleteEpisodes(podcastEpisodeIds, deleteFromDatabase: false);

    final podcast = _podcastMap[podcastId]!;
    // final dir = await getApplicationDocumentsDirectory();
    // final episodeImagesPath = "${dir.path}/${podcast.id}";
    // await Directory(episodeImagesPath).delete(recursive: true);
    try {
      await File(podcast.imagePath).delete();
    } catch (_) {}
    if (_podcastMap.remove(podcastId) != null) deletedIds.add(podcastId);
    await _dbHelper.delPodcast(podcastId);
    notifyListeners();
  }

  /// Isolateable function that fetches a podcast from an rss feed url.
  static Future<(PodcastBrief?, List<EpisodeBrief>)> _fetchFeed(
    String feedUrl,
  ) async {
    PodcastBrief? podcast;
    List<EpisodeBrief> episodes = [];
    final dio = Dio(
      BaseOptions(
        connectTimeout: Duration(seconds: 20),
        receiveTimeout: Duration(seconds: 60),
      ),
    );
    try {
      final response = await dio.get<List<int>>(
        feedUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      if (response.data != null) {
        final xmlContent = utf8.decode(response.data!, allowMalformed: true);
        final feed = RssFeed.parse(xmlContent);
        final parsedPubDates = extractRssItemPubDates(xmlContent);
        final digest = sha256.convert(response.data!);
        podcast = PodcastBrief.fromFeed(
          feed,
          response.redirects.isEmpty ? feedUrl : response.realUri.toString(),
          digest.toString(),
        );
        final items = feed.items ?? [];
        for (int i = 0; i < items.length; i++) {
          final item = items[i];
          episodes.add(
            EpisodeBrief.fromRssItem(
              item,
              podcast.id,
              podcast.title,
              i,
              "",
              Colors.teal,
              parsedPubDate:
                  i < parsedPubDates.length ? parsedPubDates[i] : null,
            ),
          );
        }
        episodes = episodes.whereNot((e) => e.enclosureUrl == "").toList();
      }
    } catch (e) {
      developer.log(e.toString());
    } finally {
      dio.close();
    }
    return (podcast, episodes);
  }

  /// Adds a podcast and its episodes denoted by its rss feed url.
  /// Not safe to call from the background.
  /// If the podcast is already subscribed to, uses data from [EpisodeState].
  /// Otherwise tries to fetch the rss feed and parse it.
  /// Episodes kept only as temp ids, [EpisodeBrief]s are kept in [EpisodeState]
  Future<(String, List<int>)?> addPodcastByUrl(String feedUrl) async {
    (String, List<int>)? ret;
    switch (checkPodcast(feedUrl)) {
      case String id:
        await _cachePodcast(id);
        final episodeIds = await _episodeState.getEpisodes(
          podcastIds: [id],
          limit: 100,
        );
        ret = (id, episodeIds);
      case null:
        var (podcast, episodes) = await Isolater(_fetchFeed).run(feedUrl);
        if (podcast != null) {
          final id = checkPodcast(podcast.rssUrl);
          if (id != null) {
            await _cachePodcast(id);
            final episodeIds = await _episodeState.getEpisodes(
              podcastIds: [id],
              limit: 100,
            );
            ret = (id, episodeIds);
            return ret;
          }
          try {
            podcast = await podcast.withColorFromImage();
          } catch (e) {
            return ret;
          }
          episodes = episodes
              .map((e) => e.copyWith(primaryColor: podcast!.primaryColor))
              .toList();
          final episodeIds = _episodeState.addRemoteEpisodes(episodes);
          _remotePodcastMap[podcast.id] = podcast;
          ret = (podcast.id, episodeIds);
        }
    }
    notifyListeners();
    return ret;
  }

  /// Removes remote podcast from the remote podcast map.
  void removeRemotePodcast(String remotePodcastId) {
    _remotePodcastMap.remove(remotePodcastId);
  }

  /// Isolateable function that prepares a remote podcast for saving into database.
  static Future<(PodcastBrief, List<EpisodeBrief>)> _persistFeed(
    (PodcastBrief, List<EpisodeBrief>) data,
  ) async {
    var (podcast, episodes) = data;
    try {
      final path = await downloadPodcastImage(podcast);
      podcast = podcast.copyWith(imagePath: path);
    } catch (e) {
      podcast = podcast.copyWith(imagePath: "");
    }
    // final episodeImagesPath = "${dir.path}/${podcast.id}";
    // final episodeImagesFolder = Directory(episodeImagesPath);
    // if (!episodeImagesFolder.existsSync()) episodeImagesFolder.createSync();
    // for (var episode in episodes) {
    //   try {
    //     var imageResponse = await Dio().get<List<int>>(episode.episodeImageUrl,
    //         options: Options(
    //             responseType: ResponseType.bytes,
    //             receiveTimeout: Duration(seconds: 90)));
    //     var image = img.decodeImage(Uint8List.fromList(imageResponse.data!))!;
    //     final imageDigest = sha256.convert(imageResponse.data!);
    //     final imagePath = "$episodeImagesPath/${imageDigest.toString()}.png";
    //     final imageFile = File(imagePath);
    //     if (!imageFile.existsSync()) {
    //       img.Image? thumbnail = img.copyResize(image, width: 300);
    //       File(imagePath).writeAsBytesSync(img.encodePng(thumbnail));
    //     }
    //     episode = episode.copyWith(episodeImagePath: imagePath);
    //   } catch (e) {
    //     episode = episode.copyWith(episodeImagePath: "");
    //   }
    // }

    episodes.sortBy<num>((episode) => episode.pubDate);
    episodes = episodes
        .mapIndexed((i, episode) => episode.copyWith(number: i + 1))
        .toList();
    return (podcast, episodes);
  }

  /// Subscribes to a remote podcast. Not safe to call from the background.
  Future<(String, List<int>)?> subscribeRemotePodcast(
    String podcastId,
    List<int> episodeIds,
  ) async {
    (String, List<int>)? ret;
    if (_remotePodcastMap.containsKey(podcastId)) {
      final podcastRemote = _remotePodcastMap[podcastId]!;
      final episodesRemote = episodeIds
          .map((episodeId) => _episodeState[episodeId])
          .toList();
      if (podcastRemote.provider.contains('fireside')) {
        var data = FiresideData(
          podcastId,
          podcastRemote.webpage,
        ); // TODO: Move this into the isolate
        try {
          await data.fatchData();
        } catch (e) {
          developer.log(e.toString(), name: 'Fatch fireside data error');
        }
      }
      var (podcastLocal, episodesLocal) = await Isolater(_persistFeed)
          .run((podcastRemote, episodesRemote));
      await _dbHelper.savePodcastLocal(
        podcastLocal,
        _settingState.newPodcastAutoDownload.get(),
      );
      if (episodesLocal.isNotEmpty) {
        await _dbHelper.saveNewPodcastEpisodes(episodesLocal, _settingState);
      }
      await addPodcastToGroup(podcastId: podcastId, groupId: homeGroupId);

      await _cachePodcast(podcastId);
      final newEpisodeIds = await _episodeState.getEpisodes(
        podcastIds: [podcastId],
        limit: 100,
      );
      ret = (podcastId, newEpisodeIds);

      removeRemotePodcast(podcastId);
      _episodeState.removeRemoteEpisodes(episodeIds);
    }
    return ret;
  }

  /// Subscribes to a podcast denoted by its url. Returns the podcast id.
  /// Safe to call from the background.
  Future<String?> subscribePodcastByUrl(String feedUrl) async {
    final settings = background ? BackgroundSettingState() : _settingState;
    await settings.ready;
    final existingId = checkPodcast(feedUrl);
    if (existingId != null) return existingId;
    final (fetchedPodcast, fetchedEpisodes) = await Isolater(_fetchFeed)
        .run(feedUrl);
    if (fetchedPodcast == null) return null;
    // Different OPML URLs can redirect to the same feed. Serialize the save
    // against its final URL and check the database again after acquiring it.
    return TaskScheduler.synchronized(
      'subscribe:${fetchedPodcast.rssUrl}',
      () async {
        final existingId =
            checkPodcast(fetchedPodcast.rssUrl) ??
            await _dbHelper.checkPodcast(fetchedPodcast.rssUrl);
        if (existingId != null) {
          if (!podcastExists(existingId)) await _cachePodcast(existingId);
          return existingId;
        }
        PodcastBrief podcast;
        try {
          podcast = await fetchedPodcast.withColorFromImage();
        } catch (e) {
          return null;
        }
        final episodes = fetchedEpisodes
            .map((e) => e.copyWith(primaryColor: podcast.primaryColor))
            .toList();
        if (podcast.provider.contains('fireside')) {
          var data = FiresideData(
            podcast.id,
            podcast.webpage,
          ); // TODO: Move this into the isolate
          try {
            await data.fatchData();
          } catch (e) {
            developer.log(e.toString(), name: 'Fatch fireside data error');
          }
        }
        final (podcastLocal, episodesLocal) = await Isolater(_persistFeed)
            .run((podcast, episodes));
        await _dbHelper.savePodcastLocal(
          podcastLocal,
          settings.newPodcastAutoDownload.get(),
        );
        if (episodesLocal.isNotEmpty) {
          await _dbHelper.saveNewPodcastEpisodes(episodesLocal, settings);
        }
        await _cachePodcast(podcast.id);
        await addPodcastToGroup(podcastId: podcast.id, groupId: homeGroupId);
        return podcast.id;
      },
    );
  }

  /// Subscribes to podcasts stored in an opml file. Safe to call from the background.
  Future<void> subscribeOpml(String opml) async {
    opmlProgress.reset();
    var rssExp = RegExp(r'^(https?):\/\/(.*)');
    Map<String, List<OpmlOutline>> data = PodcastsBackup.parseOPML(opml);
    List<(String, List<String>)> groups = [];
    for (var entry in data.entries) {
      final group = (entry.key, <String>[]);
      var list = entry.value.reversed;
      for (var rss in list) {
        var rssLink = rss.xmlUrl == null
            ? null
            : rssExp.stringMatch(rss.xmlUrl!);
        if (rssLink != null) group.$2.add(rssLink);
      }
      groups.add(group);
    }
    final rssUrls = {for (var (_, urls) in groups) ...urls}.toList();
    opmlProgress.begin(rssUrls.length, groups.length);
    final ids = await TaskScheduler.runPool<String, String?>(rssUrls, (
      rssUrl,
    ) async {
      try {
        return await subscribePodcastByUrl(rssUrl);
      } catch (error, stackTrace) {
        developer.log(
          'Failed to import podcast',
          error: error,
          stackTrace: stackTrace,
        );
        return null;
      } finally {
        opmlProgress.subscribe();
      }
    }, concurrency: background ? 2 : 4);
    final idsByUrl = {
      for (final (index, url) in rssUrls.indexed) url: ids[index],
    };
    opmlProgress.beginAddingGroups();
    for (var (name, urls) in groups) {
      final groupId = name == "Home"
          ? homeGroupId
          : await addGroup(PodcastGroup.create(name: name));
      for (final url in urls) {
        final podcastId = idsByUrl[url];
        if (podcastId != null) {
          await addPodcastToGroup(podcastId: podcastId, groupId: groupId);
        }
      }
      opmlProgress.addGroup();
    }
    opmlProgress.finish();
  }

  /// Isolateable function that refetches a podcast and returns
  /// updated [PodcastBrief] and new [EpisodeBrief]s.
  static Future<(PodcastBrief, List<EpisodeBrief>)?> _syncFeed(
    (PodcastBrief, Set<String>) data,
  ) async {
    var (podcast, urls) = data;
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    try {
      final response = await dio.get<List<int>>(
        podcast.rssUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      if (response.data != null) {
        final digest = sha256.convert(response.data!);
        if (digest.toString() != podcast.rssHash) {
          final xmlContent = utf8.decode(response.data!, allowMalformed: true);
          final feed = RssFeed.parse(xmlContent);
          final parsedPubDates = extractRssItemPubDates(xmlContent);
          final items = feed.items ?? [];
          final newEnclosureUrls = items
              .map(urlFromRssItem)
              .whereNot((url) => url == "")
              .toSet();
          final onlyNew = newEnclosureUrls.difference(urls);
          final onlyNewEpisodes = <EpisodeBrief>[];
          for (int i = 0; i < items.length; i++) {
            final item = items[i];
            if (onlyNew.contains(urlFromRssItem(item))) {
              onlyNewEpisodes.add(
                EpisodeBrief.fromRssItem(
                  item,
                  podcast.id,
                  podcast.title,
                  -1,
                  "",
                  Colors.teal,
                  parsedPubDate:
                      i < parsedPubDates.length ? parsedPubDates[i] : null,
                ),
              );
            }
          }
          onlyNewEpisodes.sortBy<num>((episode) => episode.pubDate);
          var podcastNew = podcast.withUpdatedInfo(
            feed,
            response.redirects.isEmpty
                ? podcast.rssUrl
                : response.realUri.toString(),
            digest.toString(),
            onlyNewEpisodes.length,
          );
          if (podcastNew.imageUrl != podcast.imageUrl) {
            try {
              await downloadPodcastImage(podcastNew);
            } catch (error, stackTrace) {
              developer.log(
                'Failed to update podcast artwork',
                error: error,
                stackTrace: stackTrace,
              );
              // Retry the artwork on the next sync without losing new episodes.
              podcastNew = podcastNew.copyWith(
                imageUrl: podcast.imageUrl,
                rssHash: podcast.rssHash,
              );
            }
          }
          return (podcastNew, onlyNewEpisodes);
        }
      }
      return null;
    } catch (e) {
      return null;
    } finally {
      dio.close();
    }
  }

  /// Syncs a podcast already in the database. Returns the number of new episodes.
  /// Safe to call from the background.
  Future<int?> syncPodcast(String podcastId) async {
    dev.log("${DateTime.now()} - Syncing podcast with id: $podcastId");
    EpisodeState eState;
    TsacdopSettings settings;
    if (background) {
      settings = BackgroundSettingState();
      await settings.ready;
      eState = EpisodeState();
      eState.settingState = settings;
    } else {
      settings = _settingState;
      eState = _episodeState;
    }
    await _cachePodcast(podcastId);
    final episodes = await eState.getEpisodes(podcastIds: [podcastId]);
    await eState.checkUnsetNew(episodes, syncing: true);
    var result = await Isolater(_syncFeed).run((
      _podcastMap[podcastId]!,
      episodes.map((e) => eState[e].enclosureUrl).toSet(),
    ));
    if (result != null) {
      var (podcast, newEpisodes) = result;
      if (_podcastMap[podcastId]!.imageUrl != podcast.imageUrl) {
        try {
          podcast = await podcast.withColorFromImage();
        } catch (error, stackTrace) {
          developer.log(
            'Failed to extract podcast artwork color',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
      newEpisodes = newEpisodes
          .map((e) => e.copyWith(primaryColor: podcast.primaryColor))
          .toList();
      await _dbHelper.saveSyncedPodcast(podcast, newEpisodes, settings);
      _podcastMap[podcastId] = podcast;

      if (podcast.autoDownload) {
        final savedEpisodes = await eState.getEpisodes(
          podcastIds: [podcastId],
          filterNew: true,
          filterDownloaded: false,
        );
        await startAutoDownload(savedEpisodes.map((e) => eState[e]).toList());
      }
      await settings.lastSyncTime.set(DateTime.now());
      notifyListeners();
      return newEpisodes.length;
    }
    return null;
  }

  /// Syncs all podcasts.
  /// Safe to call from the background.
  Future<int>
  syncAllPodcasts() => TaskScheduler.coalesce('sync_all_podcasts', () async {
    final ids = await getPodcasts();
    final syncIds = ids.where((id) => !_podcastMap[id]!.noAutoSync);
    final counts = await TaskScheduler.runPool<String, int?>(syncIds, (
      id,
    ) async {
      try {
        return await syncPodcast(id);
      } catch (error, stackTrace) {
        developer.log(
          'Failed to sync podcast $id',
          error: error,
          stackTrace: stackTrace,
        );
        return null;
      }
    }, concurrency: background ? 2 : 4);
    final total = counts.fold<int>(0, (sum, c) => sum + (c ?? 0));
    final downloader = _downloader;
    await downloader.ready;
    await downloader.autoDelete();
    if (!kReleaseMode) {
      final dir = await getApplicationDocumentsDirectory();
      final logFile = File(path.join(dir.path, "syncLog.txt"));
      await logFile.writeAsString(
        "\n${DateTime.now()} - Synced all. Background: $background, new episodes: $total",
        mode: FileMode.append,
      );
    }
    return total;
  });

  /// Starts downloading the episodes. Safe to call from the background.
  Future<void> startAutoDownload(List<EpisodeBrief> episodes) async {
    if (episodes.length < 100 && episodes.isNotEmpty) {
      final downloader = _downloader;
      await downloader.ready;
      for (var episode in episodes) {
        await downloader.autoDownload(episode);
      }
    }
  }

  /// Changes the given properties of the given podcasts.
  Future<void> changePodcastProperty(
    List<String> ids, {
    bool? noAutoSync,
    bool? autoDownload,
    int? skipSecondsStart,
    int? skipSecondsEnd,
  }) async {
    assert(
      ids.every((id) => _podcastMap.keys.contains(id)),
      "saveNoAutoSync called with unknown id",
    );
    await _dbHelper.savePodcastProperties(
      ids,
      noAutoSync: noAutoSync,
      autoDownload: autoDownload,
      skipSecondsStart: skipSecondsStart,
      skipSecondsEnd: skipSecondsEnd,
    );
    changedIds.clear();
    for (var id in ids) {
      _podcastMap[id] = _podcastMap[id]!.copyWith(
        noAutoSync: noAutoSync,
        autoDownload: autoDownload,
        skipSecondsStart: skipSecondsStart,
        skipSecondsEnd: skipSecondsEnd,
      );
      changedIds.add(id);
    }
    if (changedIds.isNotEmpty) {
      podcastChange = !podcastChange;
      notifyListeners();
    }
  }

  List<String> findPodcastGroups(String podcastId) {
    List<String> result = [];
    for (var group in _groupMap.values) {
      if (group.podcastIds.contains(podcastId)) {
        result.add(group.id);
      }
    }
    return result;
  }

  /// Add podcast into the group.
  Future<void> addPodcastToGroup({
    required String podcastId,
    required String groupId,
  }) async {
    _groupMap[groupId]!.addToGroup(podcastId);
    await _dbHelper.addPodcastToGroup(podcastId: podcastId, groupId: groupId);
    groupsChange = !groupsChange;
    notifyListeners();
  }

  /// Remove podcast from the group.
  Future<void> removePodcastFromGroup({
    required String podcastId,
    required String groupId,
  }) async {
    _groupMap[groupId]!.removeFromGroup(podcastId);
    await _dbHelper.removePodcastFromGroup(
      podcastId: podcastId,
      groupId: groupId,
    );
    groupsChange = !groupsChange;
    notifyListeners();
  }

  /// Add new group. If the group already exists it is replaced.
  Future<String> addGroup(PodcastGroup podcastGroup) async {
    _groupMap[podcastGroup.id] = podcastGroup;
    await _dbHelper.addGroup(podcastGroup);
    groupsChange = !groupsChange;
    notifyListeners();
    return podcastGroup.id;
  }

  /// Remove group. Its podcasts are added to home group.
  Future<void> removeGroup(String groupId) async {
    if (groupId == homeGroupId) return;
    final group = _groupMap[groupId]!;
    await _dbHelper.removeGroup(groupId);
    for (var podcastId in group.podcastIds) {
      _groupMap[homeGroupId]!.addToGroup(podcastId);
    }
    _groupMap.remove(groupId);
    groupsChange = !groupsChange;
    notifyListeners();
  }

  /// Modifies the group with the given callback.
  Future<void> modifyGroup(
    String groupId,
    FutureOr<PodcastGroup> Function(PodcastGroup group) modifier,
  ) async {
    final modifiedGroup = await modifier(_groupMap.remove(groupId)!);
    await addGroup(modifiedGroup);
  }
}
