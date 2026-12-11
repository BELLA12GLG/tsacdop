import 'package:background_downloader/background_downloader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/general_dialog.dart';
import '../../../core/route/page_route.dart';
import '../../download/state/download_state.dart';
import '../../download/state/episode_task.dart';
import '../../episode/detail/widget/episode_detail.dart';

class _PodcastDownloadGroup {
  final String podcastId;
  final String podcastTitle;
  final ImageProvider avatarImage;
  final List<int> episodeIds;

  _PodcastDownloadGroup({
    required this.podcastId,
    required this.podcastTitle,
    required this.avatarImage,
    required this.episodeIds,
  });
}

class DownloadList extends StatefulWidget {
  const DownloadList({super.key});

  @override
  State<DownloadList> createState() => _DownloadListState();
}

Widget _downloadButton(EpisodeTask task, BuildContext context) {
  var downloader = Provider.of<DownloadState>(context, listen: false);
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      switch (task.status?.status) {
        null || .enqueued || .waitingToRetry => IconButton(
          splashRadius: 20,
          icon: Icon(Icons.pause_circle_filled),
          onPressed: () => downloader.pauseDownload(task.episodeId),
        ),
        .running => IconButton(
          splashRadius: 20,
          icon: Icon(Icons.pause_circle_filled),
          onPressed: () => downloader.pauseDownload(task.episodeId),
        ),
        .complete => Center(),
        .failed || .canceled || .notFound => IconButton(
          splashRadius: 20,
          icon: Icon(Icons.refresh, color: Colors.red),
          onPressed: () => downloader.retryDownload(task.episodeId),
        ),
        .paused => IconButton(
          splashRadius: 20,
          icon: Icon(Icons.play_circle_filled),
          onPressed: () => downloader.resumeDownload(task.episodeId),
        ),
      },
      IconButton(
        splashRadius: 20,
        icon: Icon(Icons.close),
        onPressed: () => downloader.removeOngoingDownload(task.episodeId),
      ),
    ],
  );
}

class _DownloadListState extends State<DownloadList> {
  final Set<String> _collapsedPodcastIds = {};
  final Set<int> _selectedIds = {};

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

  List<_PodcastDownloadGroup> _groupTasks(
    BuildContext context,
    List<int> ids,
  ) {
    final eState = context.episodeState;
    final Map<String, _PodcastDownloadGroup> groups = {};
    for (final id in ids) {
      final ep = eState[id];
      groups.putIfAbsent(
        ep.podcastId,
        () => _PodcastDownloadGroup(
          podcastId: ep.podcastId,
          podcastTitle: ep.podcastTitle,
          avatarImage: ep.avatarImage,
          episodeIds: [],
        ),
      );
      groups[ep.podcastId]!.episodeIds.add(id);
    }
    return groups.values.toList();
  }

  Future<void> _confirmBatchDelete(
    BuildContext context,
    DownloadState dState,
    List<int> episodeIds,
    String title,
  ) async {
    if (episodeIds.isEmpty) return;
    final s = context.s;
    final confirmed = await generalDialog(
      context,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      content: Text(
        '${s.batchDelete} (${s.downloadDirectoryEpisodes(episodeIds.length)})',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(s.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            s.confirm,
            style: TextStyle(color: context.error),
          ),
        ),
      ],
    );
    if (confirmed == true) {
      await dState.batchRemoveDownloads(episodeIds);
      if (mounted) {
        setState(() {
          _selectedIds.removeAll(episodeIds);
        });
      }
    }
  }

  void _toggleSelection(int episodeId) {
    setState(() {
      if (_selectedIds.contains(episodeId)) {
        _selectedIds.remove(episodeId);
      } else {
        _selectedIds.add(episodeId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<DownloadState, List<int>>(
      selector: (_, dState) => dState.ongoingEpisodeTasks.keys.toList(),
      builder: (context, ids, __) {
        if (ids.isEmpty) {
          if (_selectedIds.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _selectedIds.isNotEmpty) {
                setState(() => _selectedIds.clear());
              }
            });
          }
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }

        final dState = Provider.of<DownloadState>(context, listen: false);
        final groups = _groupTasks(context, ids);
        final s = context.s;

        // Prune stale selected IDs that are no longer in ongoingEpisodeTasks
        final validSelected = _selectedIds.where(ids.contains).toList();
        final bool hasSelection = validSelected.isNotEmpty;
        final List<int> targetIds = hasSelection ? validSelected : ids;

        final activeIds = targetIds.where((id) {
          final task = dState.ongoingEpisodeTasks[id];
          return task != null && _isTaskActive(task);
        }).toList();

        final resumableIds = targetIds.where((id) {
          final task = dState.ongoingEpisodeTasks[id];
          return task != null && _isTaskResumable(task);
        }).toList();

        return SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == 0) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 4.0,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (hasSelection) ...[
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            splashRadius: 18,
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () =>
                                setState(() => _selectedIds.clear()),
                          ),
                          Text(
                            s.selected(validSelected.length),
                            style: context.textTheme.titleSmall?.copyWith(
                              color: context.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ] else
                          Text(
                            s.downloadDirectoryEpisodes(ids.length),
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: context.textColor.withValues(alpha: 0.7),
                            ),
                          ),
                        const Spacer(),
                        if (hasSelection)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            splashRadius: 18,
                            tooltip: validSelected.length == ids.length
                                ? s.deselectAll
                                : s.selectAll,
                            icon: Icon(
                              validSelected.length == ids.length
                                  ? Icons.deselect
                                  : Icons.select_all,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                if (validSelected.length == ids.length) {
                                  _selectedIds.clear();
                                } else {
                                  _selectedIds.addAll(ids);
                                }
                              });
                            },
                          ),
                        if (activeIds.isNotEmpty)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            splashRadius: 18,
                            tooltip: hasSelection ? s.batchPause : s.pauseAll,
                            icon: Icon(
                              Icons.pause_circle_outline,
                              size: 20,
                              color: context.primaryColor,
                            ),
                            onPressed: () =>
                                dState.batchPauseDownloads(activeIds),
                          ),
                        if (resumableIds.isNotEmpty)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            splashRadius: 18,
                            tooltip: hasSelection
                                ? s.batchDownload
                                : s.resumeAll,
                            icon: Icon(
                              Icons.play_circle_outline,
                              size: 20,
                              color: context.primaryColor,
                            ),
                            onPressed: () =>
                                dState.batchResumeDownloads(resumableIds),
                          ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          splashRadius: 18,
                          tooltip: s.batchDelete,
                          icon: Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: context.error,
                          ),
                          onPressed: () => _confirmBatchDelete(
                            context,
                            dState,
                            targetIds,
                            hasSelection
                                ? s.selected(validSelected.length)
                                : s.downloading,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final group = groups[index - 1];
                final isCollapsed = _collapsedPodcastIds.contains(
                  group.podcastId,
                );
                final groupActiveIds = group.episodeIds.where((id) {
                  final task = dState.ongoingEpisodeTasks[id];
                  return task != null && _isTaskActive(task);
                }).toList();
                final groupResumableIds = group.episodeIds.where((id) {
                  final task = dState.ongoingEpisodeTasks[id];
                  return task != null && _isTaskResumable(task);
                }).toList();
                final allGroupSelected =
                    group.episodeIds.isNotEmpty &&
                    group.episodeIds.every(_selectedIds.contains);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      dense: true,
                      onTap: () {
                        setState(() {
                          if (isCollapsed) {
                            _collapsedPodcastIds.remove(group.podcastId);
                          } else {
                            _collapsedPodcastIds.add(group.podcastId);
                          }
                        });
                      },
                      onLongPress: () {
                        setState(() {
                          if (allGroupSelected) {
                            _selectedIds.removeAll(group.episodeIds);
                          } else {
                            _selectedIds.addAll(group.episodeIds);
                          }
                        });
                      },
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundImage: group.avatarImage,
                      ),
                      title: Text(
                        group.podcastTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        s.downloadDirectoryEpisodes(group.episodeIds.length),
                        style: context.textTheme.bodySmall,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (groupActiveIds.isNotEmpty)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              splashRadius: 18,
                              tooltip: s.batchPause,
                              icon: Icon(
                                Icons.pause_circle_outline,
                                size: 20,
                                color: context.primaryColor,
                              ),
                              onPressed: () =>
                                  dState.batchPauseDownloads(groupActiveIds),
                            ),
                          if (groupResumableIds.isNotEmpty)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              splashRadius: 18,
                              tooltip: s.batchDownload,
                              icon: Icon(
                                Icons.play_circle_outline,
                                size: 20,
                                color: context.primaryColor,
                              ),
                              onPressed: () => dState.batchResumeDownloads(
                                groupResumableIds,
                              ),
                            ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            splashRadius: 18,
                            tooltip: s.batchDelete,
                            icon: Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: context.error,
                            ),
                            onPressed: () => _confirmBatchDelete(
                              context,
                              dState,
                              group.episodeIds,
                              group.podcastTitle,
                            ),
                          ),
                          Icon(
                            isCollapsed
                                ? Icons.expand_more
                                : Icons.expand_less,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    if (!isCollapsed)
                      ...group.episodeIds.map(
                        (epId) => Selector<DownloadState, EpisodeTask?>(
                          selector: (_, state) =>
                              state.ongoingEpisodeTasks[epId],
                          builder: (context, task, __) {
                            if (task == null) return const SizedBox.shrink();
                            final episode =
                                context.episodeState[task.episodeId];
                            final isSelected = _selectedIds.contains(
                              task.episodeId,
                            );
                            return Container(
                              color: isSelected
                                  ? context.primaryColor.withValues(alpha: 0.12)
                                  : null,
                              padding: const EdgeInsets.only(left: 12.0),
                              child: ListTile(
                                onTap: () {
                                  if (_selectedIds.isNotEmpty) {
                                    _toggleSelection(task.episodeId);
                                  } else {
                                    Navigator.push(
                                      context,
                                      ScaleRoute(
                                        page: EpisodeDetail(task.episodeId),
                                      ),
                                    );
                                  }
                                },
                                onLongPress: () =>
                                    _toggleSelection(task.episodeId),
                                title: SizedBox(
                                  height: 40,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: <Widget>[
                                      Expanded(
                                        flex: 5,
                                        child: Text(
                                          episode.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 1,
                                        child:
                                            task.progress != null &&
                                                task.progress!.progress >= 0
                                            ? Container(
                                                width: 40.0,
                                                height: 20.0,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 2,
                                                    ),
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      const BorderRadius.all(
                                                        Radius.circular(6),
                                                      ),
                                                  color: Colors.red,
                                                ),
                                                child: Text(
                                                  '${(task.progress!.progress * 100).toInt()}%',
                                                  textAlign: TextAlign.center,
                                                  maxLines: 1,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              )
                                            : const SizedBox(height: 40),
                                      ),
                                    ],
                                  ),
                                ),
                                subtitle: SizedBox(
                                  height: 2,
                                  child: LinearProgressIndicator(
                                    value: task.progress?.progress ?? 0,
                                  ),
                                ),
                                leading: isSelected
                                    ? CircleAvatar(
                                        radius: 18,
                                        backgroundColor: context.primaryColor,
                                        child: const Icon(
                                          Icons.check,
                                          size: 18,
                                          color: Colors.white,
                                        ),
                                      )
                                    : CircleAvatar(
                                        radius: 18,
                                        backgroundImage: episode.avatarImage,
                                      ),
                                trailing: _downloadButton(task, context),
                              ),
                            );
                          },
                        ),
                      ),
                    Divider(
                      height: 1,
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
                    ),
                  ],
                );
              },
              childCount: groups.length + 1,
            ),
          ),
        );
      },
    );
  }
}
