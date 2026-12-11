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
import '../../../core/service/database.dart';
import '../../download/state/download_state.dart';
import '../../download/state/episode_task.dart';
import '../../episode/state/episode_brief.dart';
import '../../episode/state/episode_state.dart';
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
        await for (final entity in dir.list(recursive: true, followLinks: false)) {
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
                        TextButton.icon(
                          onPressed: () =>
                              dState.batchPauseDownloads(activeTasks),
                          icon: const Icon(Icons.pause, size: 18),
                          label: Text(s.pauseAll),
                        ),
                      if (resumableTasks.isNotEmpty)
                        TextButton.icon(
                          onPressed: () =>
                              dState.batchResumeDownloads(resumableTasks),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text(s.resumeAll),
                        ),
                    ],
                  ),
                  SliverAppBar(
                    pinned: true,
                    leading: const SizedBox.shrink(),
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
                          s.noEpisodeDownload,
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
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              leading: CircleAvatar(
                                radius: 24,
                                backgroundImage: dir.sampleEpisode.avatarImage,
                              ),
                              title: Text(
                                dir.podcastTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Wrap(
                                spacing: 10,
                                children: [
                                  Text(s.downloadDirectoryEpisodes(dir.totalCount)),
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
                            const Divider(height: 1),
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
  int _tabIndex = 0; // 0: downloaded & tasks, 1: available to download
  List<int> _downloadedIds = [];
  List<int> _availableIds = [];
  final Set<int> _selectedIds = {};
  bool _loading = true;
  bool _busy = false;

  EpisodeState get eState => Provider.of<EpisodeState>(context, listen: false);

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
  }

  Future<void> _loadEpisodes() async {
    final downloaded = await eState.getEpisodes(
      podcastIds: [widget.podcastId],
      filterDownloaded: true,
      sortBy: Sorter.downloadDate,
      sortOrder: SortOrder.desc,
    );
    final available = await eState.getEpisodes(
      podcastIds: [widget.podcastId],
      filterDownloaded: false,
      sortBy: Sorter.pubDate,
      sortOrder: SortOrder.desc,
      limit: 60,
    );
    if (mounted) {
      setState(() {
        _downloadedIds = downloaded;
        _availableIds = available;
        _loading = false;
      });
    }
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
    if (_tabIndex == 1) {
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

  Future<void> _runBatch(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _loadEpisodes();
    } finally {
      if (mounted) {
        setState(() {
          _selectedIds.clear();
          _busy = false;
        });
      }
    }
  }

  String _formatDate(int millis) {
    if (millis <= 0) return '';
    return DateFormat.yMMMd().format(
      DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toLocal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dState = context.watch<DownloadState>();
    final items = _currentItems(dState);
    final s = context.s;
    final allSelected =
        items.isNotEmpty && items.every((id) => _selectedIds.contains(id));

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

    final selectedToDownload = _selectedIds
        .where(
          (id) =>
              !eState[id].isDownloaded &&
              !dState.ongoingEpisodeTasks.containsKey(id),
        )
        .toList();
    final selectedToPause = _selectedIds.where((id) {
      final task = dState.ongoingEpisodeTasks[id];
      return task != null && _isTaskActive(task);
    }).toList();
    final selectedToResume = _selectedIds.where((id) {
      final task = dState.ongoingEpisodeTasks[id];
      return task != null && _isTaskResumable(task);
    }).toList();
    final selectedToDelete = _selectedIds
        .where(
          (id) =>
              eState[id].isDownloaded ||
              dState.ongoingEpisodeTasks.containsKey(id),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: CustomBackButton(),
        title: Row(
          children: [
            CircleAvatar(radius: 16, backgroundImage: widget.avatarImage),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.podcastTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (dirActiveIds.isNotEmpty)
            IconButton(
              tooltip: s.pauseAll,
              icon: const Icon(Icons.pause_circle_outline),
              onPressed: () => dState.batchPauseDownloads(dirActiveIds),
            ),
          if (dirResumableIds.isNotEmpty)
            IconButton(
              tooltip: s.resumeAll,
              icon: const Icon(Icons.play_circle_outline),
              onPressed: () => dState.batchResumeDownloads(dirResumableIds),
            ),
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  if (allSelected) {
                    _selectedIds.removeAll(items);
                  } else {
                    _selectedIds.addAll(items);
                  }
                });
              },
              child: Text(allSelected ? s.deselectAll : s.selectAll),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 0, label: Text(s.downloadTabDownloaded)),
                ButtonSegment(value: 1, label: Text(s.downloadTabAvailable)),
              ],
              selected: {_tabIndex},
              onSelectionChanged: (selection) {
                setState(() {
                  _tabIndex = selection.first;
                  _selectedIds.clear();
                });
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? Center(child: Text(s.noEpisodeDownload))
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final id = items[index];
                          final ep = eState[id];
                          final task = dState.ongoingEpisodeTasks[id];
                          final selected = _selectedIds.contains(id);
                          final progress = task?.progress?.progress ?? 0.0;

                          return ListTile(
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedIds.remove(id);
                                } else {
                                  _selectedIds.add(id);
                                }
                              });
                            },
                            leading: Checkbox(
                              value: selected,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedIds.add(id);
                                  } else {
                                    _selectedIds.remove(id);
                                  }
                                });
                              },
                            ),
                            title: Text(
                              ep.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      _formatDate(
                                        ep.downloadDate > 0
                                            ? ep.downloadDate
                                            : ep.pubDate,
                                      ),
                                    ),
                                    if (ep.enclosureSize > 0) ...[
                                      const SizedBox(width: 12),
                                      Text('${ep.enclosureSize ~/ 1000000} Mb'),
                                    ],
                                    if (task != null) ...[
                                      const SizedBox(width: 12),
                                      Text('${(progress * 100).toInt()}%'),
                                    ],
                                  ],
                                ),
                                if (task != null) ...[
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: progress > 0 ? progress : null,
                                  ),
                                ],
                              ],
                            ),
                            trailing: _buildItemTrailing(dState, ep, task),
                          );
                        },
                      ),
          ),
          if (_selectedIds.isNotEmpty)
            SafeArea(
              top: false,
              child: Material(
                elevation: 8,
                color: context.colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (selectedToDownload.isNotEmpty)
                        FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _runBatch(
                                  () => dState.manualDownload(
                                    context,
                                    selectedToDownload,
                                  ),
                                ),
                          icon: const Icon(Icons.download, size: 18),
                          label: Text(
                            '${s.batchDownload} (${selectedToDownload.length})',
                          ),
                        ),
                      if (selectedToPause.isNotEmpty)
                        FilledButton.tonalIcon(
                          onPressed: _busy
                              ? null
                              : () => _runBatch(
                                  () => dState.batchPauseDownloads(
                                    selectedToPause,
                                  ),
                                ),
                          icon: const Icon(Icons.pause, size: 18),
                          label: Text(
                            '${s.batchPause} (${selectedToPause.length})',
                          ),
                        ),
                      if (selectedToResume.isNotEmpty)
                        FilledButton.tonalIcon(
                          onPressed: _busy
                              ? null
                              : () => _runBatch(
                                  () => dState.batchResumeDownloads(
                                    selectedToResume,
                                  ),
                                ),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text(
                            '${s.batchResume} (${selectedToResume.length})',
                          ),
                        ),
                      if (selectedToDelete.isNotEmpty)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: context.error,
                          ),
                          onPressed: _busy
                              ? null
                              : () => _runBatch(
                                  () => dState.batchRemoveDownloads(
                                    selectedToDelete,
                                  ),
                                ),
                          icon: const Icon(LineIcons.alternateTrash, size: 18),
                          label: Text(
                            '${s.batchDelete} (${selectedToDelete.length})',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemTrailing(
    DownloadState dState,
    EpisodeBrief ep,
    EpisodeTask? task,
  ) {
    if (task != null) {
      if (_isTaskActive(task)) {
        return IconButton(
          icon: const Icon(Icons.pause),
          onPressed: () => dState.pauseDownload(ep.id),
        );
      }
      if (_isTaskResumable(task)) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.play_arrow),
              onPressed: () => dState.batchResumeDownloads([ep.id]),
            ),
            IconButton(
              icon: const Icon(LineIcons.alternateTrash),
              onPressed: () => _runBatch(() => dState.removeDownload(ep.id)),
            ),
          ],
        );
      }
    }
    if (ep.isDownloaded) {
      return IconButton(
        icon: const Icon(LineIcons.alternateTrash),
        onPressed: () => _runBatch(() => dState.removeDownload(ep.id)),
      );
    }
    return IconButton(
      icon: const Icon(Icons.download),
      onPressed: () => dState.manualDownload(context, [ep.id]),
    );
  }
}
