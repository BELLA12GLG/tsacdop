import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:line_icons/line_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/custom_widget.dart';
import '../../../core/misc/general_dialog.dart';
import '../../../core/service/database.dart';
import '../../download/state/download_state.dart';
import '../../download/state/episode_task.dart';
import '../../download/widget/episode_download.dart';
import '../../episode/grid/widget/action_bar.dart';
import '../../episode/state/episode_brief.dart';
import '../../episode/state/episode_state.dart';
import '../../home/model/tab_configuration.dart';
import '../model/theme_data.dart';

class _PodcastDownloadDirectory {
  final String podcastId;
  final String podcastTitle;
  final EpisodeBrief sampleEpisode;
  final List<int> downloadedIds;
  final List<int> ongoingIds;

  _PodcastDownloadDirectory({
    required this.podcastId,
    required this.podcastTitle,
    required this.sampleEpisode,
    required this.downloadedIds,
    required this.ongoingIds,
  });

  int get totalCount => downloadedIds.length + ongoingIds.length;
}

class DownloadsManage extends StatefulWidget {
  const DownloadsManage({super.key});

  @override
  State<DownloadsManage> createState() => _DownloadsManageState();
}

class _DownloadsManageState extends State<DownloadsManage> {
  int _size = 0;
  int _fileNum = 0;
  List<int> _downloadedIds = [];
  bool _loading = true;
  int _lastOngoingCount = -1;
  late final ScrollController _controller;

  EpisodeState get eState => Provider.of<EpisodeState>(context, listen: false);

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _refreshAll();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadDownloadedIds(), _getStorageSize()]);
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadDownloadedIds() async {
    final ongoingIds = context.downloadState.ongoingEpisodeTasks.keys.toList();
    if (ongoingIds.isNotEmpty) {
      await eState.cacheEpisodes(ongoingIds);
    }
    final ids = await eState.getEpisodes(
      filterDownloaded: true,
      sortBy: Sorter.downloadDate,
      sortOrder: SortOrder.desc,
    );
    if (mounted) {
      setState(() => _downloadedIds = ids);
    }
  }

  Future<void> _getStorageSize() async {
    int size = 0;
    int fileNum = 0;
    final dirs = await getExternalStorageDirectories();
    if (dirs != null) {
      for (final dir in dirs) {
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File) {
            final stat = await entity.stat();
            size += stat.size;
            fileNum += 1;
          }
        }
      }
    }
    if (mounted) {
      setState(() {
        _size = size;
        _fileNum = fileNum;
      });
    }
  }

  List<_PodcastDownloadDirectory> _buildDirectories(DownloadState dState) {
    final Map<String, List<int>> downloadedByPodcast = {};
    final Map<String, List<int>> ongoingByPodcast = {};
    final Map<String, EpisodeBrief> sampleByPodcast = {};

    for (final id in _downloadedIds) {
      final ep = eState[id];
      sampleByPodcast.putIfAbsent(ep.podcastId, () => ep);
      downloadedByPodcast.putIfAbsent(ep.podcastId, () => []).add(id);
    }

    for (final entry in dState.ongoingEpisodeTasks.entries) {
      final id = entry.key;
      final ep = eState[id];
      sampleByPodcast.putIfAbsent(ep.podcastId, () => ep);
      ongoingByPodcast.putIfAbsent(ep.podcastId, () => []).add(id);
    }

    final dirs = <_PodcastDownloadDirectory>[];
    for (final podcastId in sampleByPodcast.keys) {
      final sample = sampleByPodcast[podcastId]!;
      dirs.add(
        _PodcastDownloadDirectory(
          podcastId: podcastId,
          podcastTitle: sample.podcastTitle,
          sampleEpisode: sample,
          downloadedIds: downloadedByPodcast[podcastId] ?? const [],
          ongoingIds: ongoingByPodcast[podcastId] ?? const [],
        ),
      );
    }

    dirs.sort((a, b) {
      final ongoingCmp = b.ongoingIds.length.compareTo(a.ongoingIds.length);
      if (ongoingCmp != 0) return ongoingCmp;
      return b.totalCount.compareTo(a.totalCount);
    });
    return dirs;
  }

  bool _isTaskActive(EpisodeTask task) {
    final status = task.status?.status;
    return status == null ||
        status == TaskStatus.enqueued ||
        status == TaskStatus.running ||
        status == TaskStatus.waitingToRetry;
  }

  bool _isTaskResumable(EpisodeTask task) {
    final status = task.status?.status;
    return status == TaskStatus.paused ||
        status == TaskStatus.failed ||
        status == TaskStatus.canceled ||
        status == TaskStatus.notFound;
  }

  @override
  Widget build(BuildContext context) {
    final dState = context.watch<DownloadState>();
    final ongoingCount = dState.ongoingEpisodeTasks.length;
    if (_lastOngoingCount != -1 && ongoingCount != _lastOngoingCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshAll();
      });
    }
    _lastOngoingCount = ongoingCount;
    final directories = _buildDirectories(dState);
    final activeTasks = dState.ongoingEpisodeTasks.values
        .where(_isTaskActive)
        .map((t) => t.episodeId)
        .toList();
    final resumableTasks = dState.ongoingEpisodeTasks.values
        .where(_isTaskResumable)
        .map((t) => t.episodeId)
        .toList();

    final Color appBarColor = context.trueBlack
        ? Colors.black
        : Theme.of(context).extension<CardColorScheme>()!.saturated;
    final s = context.s;

    return AnnotatedRegion(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: appBarColor,
        body: SafeArea(
          child: ColoredBox(
            color: context.surface,
            child: RefreshIndicator(
              onRefresh: _refreshAll,
              child: CustomScrollView(
                controller: _controller,
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    leading: CustomBackButton(),
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    backgroundColor: appBarColor,
                    actions: [
                      if (activeTasks.isNotEmpty)
                        IconButton(
                          tooltip: s.pauseAll,
                          icon: Icon(
                            Icons.pause_circle_outline,
                            color: context.primaryColor,
                          ),
                          onPressed: () =>
                              dState.batchPauseDownloads(activeTasks),
                        ),
                      if (resumableTasks.isNotEmpty)
                        IconButton(
                          tooltip: s.resumeAll,
                          icon: Icon(
                            Icons.play_circle_outline,
                            color: context.primaryColor,
                          ),
                          onPressed: () =>
                              dState.batchResumeDownloads(resumableTasks),
                        ),
                    ],
                  ),
                  SliverAppBar(
                    pinned: true,
                    leading: const Center(),
                    toolbarHeight: 100,
                    flexibleSpace: Container(
                      height: 140.0,
                      color: appBarColor,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: RichText(
                              text: TextSpan(
                                text: s.total,
                                style: TextStyle(
                                  color: context.primaryColor,
                                  fontSize: 20,
                                ),
                                children: <TextSpan>[
                                  TextSpan(
                                    text: _fileNum.toString(),
                                    style: GoogleFonts.cairo(
                                      textStyle: TextStyle(
                                        color: context.primaryColor,
                                        fontSize: 40,
                                      ),
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' ${s.episode(_fileNum)} ',
                                    style: TextStyle(
                                      color: context.primaryColor,
                                      fontSize: 20,
                                    ),
                                  ),
                                  TextSpan(
                                    text: (_size ~/ 1000000) < 1000
                                        ? (_size ~/ 1000000).toString()
                                        : (_size / 1000000000).toStringAsFixed(
                                            1,
                                          ),
                                    style: GoogleFonts.cairo(
                                      textStyle: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.secondary,
                                        fontSize: 50,
                                      ),
                                    ),
                                  ),
                                  TextSpan(
                                    text: (_size ~/ 1000000) < 1000
                                        ? 'Mb'
                                        : 'Gb',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.secondary,
                                      fontSize: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_loading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (directories.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Text(
                          s.noEpisodesFound,
                          style: context.textTheme.bodyLarge,
                        ),
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: directories.length,
                      itemBuilder: (context, index) {
                        final dir = directories[index];
                        final dirBytes = dir.downloadedIds.fold<int>(
                          0,
                          (sum, id) => sum + eState[id].enclosureSize,
                        );
                        final dirActive = dir.ongoingIds.where((id) {
                          final task = dState.ongoingEpisodeTasks[id];
                          return task != null && _isTaskActive(task);
                        }).length;
                        final dirPaused = dir.ongoingIds.where((id) {
                          final task = dState.ongoingEpisodeTasks[id];
                          return task != null && _isTaskResumable(task);
                        }).length;

                        return Column(
                          children: [
                            ListTile(
                              leading: CircleAvatar(
                                backgroundImage: dir.sampleEpisode.avatarImage,
                              ),
                              title: Text(
                                dir.podcastTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Wrap(
                                spacing: 12,
                                children: [
                                  Text(
                                    s.downloadDirectoryEpisodes(dir.totalCount),
                                  ),
                                  if (dirBytes > 0)
                                    Text('${dirBytes ~/ 1000000} Mb'),
                                  if (dirActive > 0)
                                    Text(
                                      '${s.batchDownload}: $dirActive',
                                      style: TextStyle(
                                        color: context.primaryColor,
                                      ),
                                    ),
                                  if (dirPaused > 0)
                                    Text(
                                      '${s.batchPause}: $dirPaused',
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.secondary,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => _PodcastDownloadFolderPage(
                                      podcastId: dir.podcastId,
                                      podcastTitle: dir.podcastTitle,
                                      avatarImage:
                                          dir.sampleEpisode.avatarImage,
                                    ),
                                  ),
                                );
                                await _refreshAll();
                              },
                            ),
                            const Divider(height: 2),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PodcastDownloadFolderPage extends StatefulWidget {
  final String podcastId;
  final String podcastTitle;
  final ImageProvider avatarImage;

  const _PodcastDownloadFolderPage({
    required this.podcastId,
    required this.podcastTitle,
    required this.avatarImage,
  });

  @override
  State<_PodcastDownloadFolderPage> createState() =>
      _PodcastDownloadFolderPageState();
}

class _PodcastDownloadFolderPageState
    extends State<_PodcastDownloadFolderPage> {
  bool _showAvailable = false;
  List<int> _downloadedIds = [];
  List<int> _availableIds = [];
  final List<int> _selectedList = [];
  bool _clearing = false;
  late final ScrollController _controller;

  Future<List<int>> Function(int count, {int offset}) _getEpisodeIds =
      (int _, {int offset = 0}) async => <int>[];

  EpisodeState get eState => Provider.of<EpisodeState>(context, listen: false);

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _loadAvailable();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadAvailable() async {
    final available = await eState.getEpisodes(
      podcastIds: [widget.podcastId],
      filterDownloaded: false,
      sortBy: Sorter.pubDate,
      sortOrder: SortOrder.desc,
      limit: 60,
    );
    if (mounted) {
      setState(() => _availableIds = available);
    }
  }

  Future<void> _reloadCurrent() async {
    _downloadedIds = await _getEpisodeIds(108);
    await _loadAvailable();
    if (mounted) setState(() {});
  }

  bool _isTaskActive(EpisodeTask task) {
    final status = task.status?.status;
    return status == null ||
        status == TaskStatus.enqueued ||
        status == TaskStatus.running ||
        status == TaskStatus.waitingToRetry;
  }

  bool _isTaskResumable(EpisodeTask task) {
    final status = task.status?.status;
    return status == TaskStatus.paused ||
        status == TaskStatus.failed ||
        status == TaskStatus.canceled ||
        status == TaskStatus.notFound;
  }

  List<int> _currentItems(DownloadState dState) {
    if (_showAvailable) {
      return _availableIds
          .where((id) => !dState.ongoingEpisodeTasks.containsKey(id))
          .toList();
    }
    final ongoingIds = dState.ongoingEpisodeTasks.keys
        .where((id) => eState[id].podcastId == widget.podcastId)
        .toList();
    final ongoingSet = ongoingIds.toSet();
    return [
      ...ongoingIds,
      ..._downloadedIds.where((id) => !ongoingSet.contains(id)),
    ];
  }

  int _sumSelected() =>
      _selectedList.fold(0, (size, id) => size + eState[id].enclosureSize);

  String _downloadDateToString(
    BuildContext context, {
    required int downloadDate,
    int? pubDate,
  }) {
    final s = context.s;
    final date = DateTime.fromMillisecondsSinceEpoch(
      downloadDate > 0 ? downloadDate : (pubDate ?? 0),
    );
    final diffrence = DateTime.now().toUtc().difference(date);
    if (diffrence.inHours < 24) {
      return s.hoursAgo(diffrence.inHours);
    } else if (diffrence.inDays < 7) {
      return s.daysAgo(diffrence.inDays);
    } else {
      return DateFormat.yMMMd().format(
        DateTime.fromMillisecondsSinceEpoch(
          pubDate ?? downloadDate,
          isUtc: true,
        ).toLocal(),
      );
    }
  }

  Future<void> _runBatch(Future<void> Function() action) async {
    setState(() => _clearing = true);
    try {
      await action();
      await _reloadCurrent();
    } finally {
      if (mounted) {
        setState(() {
          _clearing = false;
          _selectedList.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dState = context.watch<DownloadState>();
    final items = _currentItems(dState);
    final s = context.s;
    final Color appBarColor = context.trueBlack
        ? Colors.black
        : Theme.of(context).extension<CardColorScheme>()!.saturated;
    final allSelected =
        items.isNotEmpty && items.every((id) => _selectedList.contains(id));

    final dirOngoingIds = dState.ongoingEpisodeTasks.keys
        .where((id) => eState[id].podcastId == widget.podcastId)
        .toList();
    final dirActiveIds = dirOngoingIds.where((id) {
      final task = dState.ongoingEpisodeTasks[id];
      return task != null && _isTaskActive(task);
    }).toList();
    final dirResumableIds = dirOngoingIds.where((id) {
      final task = dState.ongoingEpisodeTasks[id];
      return task != null && _isTaskResumable(task);
    }).toList();

    final selectedToDownload = _selectedList
        .where(
          (id) =>
              !eState[id].isDownloaded &&
              !dState.ongoingEpisodeTasks.containsKey(id),
        )
        .toList();
    final selectedToPause = _selectedList.where((id) {
      final task = dState.ongoingEpisodeTasks[id];
      return task != null && _isTaskActive(task);
    }).toList();
    final selectedToResume = _selectedList.where((id) {
      final task = dState.ongoingEpisodeTasks[id];
      return task != null && _isTaskResumable(task);
    }).toList();
    final selectedToDelete = _selectedList
        .where(
          (id) =>
              eState[id].isDownloaded ||
              dState.ongoingEpisodeTasks.containsKey(id),
        )
        .toList();

    return AnnotatedRegion(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: appBarColor,
        body: SafeArea(
          child: ColoredBox(
            color: context.surface,
            child: Stack(
              children: <Widget>[
                CustomScrollView(
                  controller: _controller,
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      leading: CustomBackButton(),
                      elevation: 0,
                      scrolledUnderElevation: 0,
                      backgroundColor: appBarColor,
                      title: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundImage: widget.avatarImage,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.podcastTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.primaryColor,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        if (dirActiveIds.isNotEmpty)
                          IconButton(
                            tooltip: s.pauseAll,
                            icon: Icon(
                              Icons.pause_circle_outline,
                              color: context.primaryColor,
                            ),
                            onPressed: () =>
                                dState.batchPauseDownloads(dirActiveIds),
                          ),
                        if (dirResumableIds.isNotEmpty)
                          IconButton(
                            tooltip: s.resumeAll,
                            icon: Icon(
                              Icons.play_circle_outline,
                              color: context.primaryColor,
                            ),
                            onPressed: () =>
                                dState.batchResumeDownloads(dirResumableIds),
                          ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _showAvailable = !_showAvailable;
                              _selectedList.clear();
                            });
                          },
                          child: Text(
                            _showAvailable
                                ? s.downloadTabDownloaded
                                : s.downloadTabAvailable,
                          ),
                        ),
                        if (items.isNotEmpty)
                          IconButton(
                            tooltip: allSelected ? s.deselectAll : s.selectAll,
                            icon: Icon(
                              allSelected
                                  ? Icons.deselect
                                  : Icons.select_all,
                              color: context.primaryColor,
                            ),
                            onPressed: () {
                              setState(() {
                                if (allSelected) {
                                  _selectedList.removeWhere(items.contains);
                                } else {
                                  for (final id in items) {
                                    if (!_selectedList.contains(id)) {
                                      _selectedList.add(id);
                                    }
                                  }
                                }
                              });
                            },
                          ),
                      ],
                    ),
                    if (!_showAvailable)
                      ActionBar(
                        onConfigurationChanged: (configuration) async {
                          _getEpisodeIds = (count, {offset = -1}) =>
                              context.episodeState.getEpisodesWithConfiguration(
                                configuration,
                                count,
                                offset: offset,
                              );
                          _downloadedIds = await _getEpisodeIds(108);
                          if (mounted) setState(() {});
                        },
                        sendInitialConfig: true,
                        widgetsFirstRow: const [
                          ActionBarDropdownSortBy(0, 0),
                          ActionBarSwitchSortOrder(0, 1),
                          ActionBarSpacer(0, 2),
                          ActionBarFilterLiked(0, 3),
                          ActionBarFilterPlayed(0, 4),
                        ],
                        sortByItems: const [
                          Sorter.downloadDate,
                          Sorter.enclosureSize,
                          Sorter.enclosureDuration,
                          Sorter.pubDate,
                        ],
                        configuration: ActionBarConfiguration(
                          podcastId: widget.podcastId,
                          sortBy: Sorter.downloadDate,
                          filterDownloaded: true,
                        ),
                      ),
                    if (items.isEmpty)
                      SliverFillRemaining(
                        child: Center(child: Text(s.noEpisodesFound)),
                      )
                    else
                      SliverList.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final id = items[index];
                          final ep = eState[id];
                          final task = dState.ongoingEpisodeTasks[id];
                          final selected = _selectedList.contains(id);

                          return Column(
                            children: <Widget>[
                              ListTile(
                                onTap: () {
                                  setState(() {
                                    if (selected) {
                                      _selectedList.remove(id);
                                    } else {
                                      _selectedList.add(id);
                                    }
                                  });
                                },
                                leading: task != null
                                    ? DownloadButton(episodeId: id)
                                    : CircleAvatar(
                                        backgroundImage: ep.avatarImage,
                                      ),
                                title: Text(
                                  ep.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Row(
                                  children: [
                                    Text(
                                      _downloadDateToString(
                                        context,
                                        downloadDate: ep.downloadDate,
                                        pubDate: ep.pubDate,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    if (ep.enclosureSize != 0)
                                      Text('${ep.enclosureSize ~/ 1000000} Mb'),
                                  ],
                                ),
                                trailing: Checkbox(
                                  value: selected,
                                  onChanged: (boo) {
                                    setState(() {
                                      if (boo == true) {
                                        _selectedList.add(id);
                                      } else {
                                        _selectedList.remove(id);
                                      }
                                    });
                                  },
                                ),
                              ),
                              const Divider(height: 2),
                            ],
                          );
                        },
                      ),
                  ],
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.elasticInOut,
                  left: 16,
                  right: 16,
                  bottom: _selectedList.isEmpty ? -100 : 30,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(20.0),
                        ),
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      child: Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          if (selectedToDownload.isNotEmpty)
                            TextButton.icon(
                              onPressed: _clearing
                                  ? null
                                  : () => _runBatch(
                                      () => dState.manualDownload(
                                        context,
                                        selectedToDownload,
                                      ),
                                    ),
                              icon: const Icon(
                                Icons.download,
                                color: Colors.white,
                                size: 18,
                              ),
                              label: Text(
                                '${s.batchDownload}(${selectedToDownload.length})',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          if (selectedToPause.isNotEmpty)
                            TextButton.icon(
                              onPressed: _clearing
                                  ? null
                                  : () => _runBatch(
                                      () => dState.batchPauseDownloads(
                                        selectedToPause,
                                      ),
                                    ),
                              icon: const Icon(
                                Icons.pause,
                                color: Colors.white,
                                size: 18,
                              ),
                              label: Text(
                                '${s.batchPause}(${selectedToPause.length})',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          if (selectedToResume.isNotEmpty)
                            TextButton.icon(
                              onPressed: _clearing
                                  ? null
                                  : () => _runBatch(
                                      () => dState.batchResumeDownloads(
                                        selectedToResume,
                                      ),
                                    ),
                              icon: const Icon(
                                Icons.play_arrow,
                                color: Colors.white,
                                size: 18,
                              ),
                              label: Text(
                                '${s.batchResume}(${selectedToResume.length})',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          if (selectedToDelete.isNotEmpty)
                            TextButton.icon(
                              onPressed: _clearing
                                  ? null
                                  : () async {
                                      bool confirmed = false;
                                      await generalDialog(
                                        context,
                                        title: Text(s.removeDownload),
                                        content: Text(s.removeConfirm),
                                        actions: [
                                          TextButton(
                                            onPressed: Navigator.of(context).pop,
                                            child: Text(s.cancel),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              confirmed = true;
                                              Navigator.of(context).pop();
                                            },
                                            child: Text(
                                              s.confirm,
                                              style: TextStyle(color: context.error),
                                            ),
                                          ),
                                        ],
                                      );
                                      if (confirmed && mounted) {
                                        await _runBatch(
                                          () => dState.batchRemoveDownloads(
                                            selectedToDelete,
                                          ),
                                        );
                                      }
                                    },
                              icon: const Icon(
                                LineIcons.alternateTrash,
                                color: Colors.white,
                                size: 18,
                              ),
                              label: Text(
                                '${_sumSelected() ~/ 1000000}Mb',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
