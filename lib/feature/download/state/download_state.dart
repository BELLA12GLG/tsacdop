import 'dart:async';
import 'dart:developer' as developer;
import 'dart:developer' as dev;
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:background_downloader/background_downloader.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../core/service/database.dart';
import '../../../core/service/task_scheduler.dart';
import '../../episode/state/episode_brief.dart';
import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/general_dialog.dart';
import '../../episode/state/episode_state.dart';
import '../../settings/state/setting_state.dart';
import 'download_cleanup.dart';
import 'download_files.dart';
import 'episode_task.dart';

/// State object that manages episode downloads. [EpisodeState] aware.
/// Uses [FileDownloader] database tracking for only ongoing downloads.
class DownloadState extends ChangeNotifier {
  final DBHelper _dbHelper = DBHelper();
  late SettingState _settingState = SettingState();
  late EpisodeState _episodeState;
  bool background = true;

  set context(BuildContext context) {
    _settingState = context.settingState;
    _episodeState = context.episodeState;
    background = false;
  }

  /// Downloader instance.
  late final FileDownloader downloader = FileDownloader();

  /// Tasks that are [TaskStatus.isNotFinalState]
  /// episode id : [EpisodeTask]
  final Map<int, EpisodeTask> ongoingEpisodeTasks = {};

  StreamSubscription<TaskUpdate>? _taskUpdateSubscription;
  StreamSubscription<TaskRecord>? _taskRecordSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivityStream;
  bool _disposed = false;
  final Future<void> Function()? _initializeOverride;
  final Map<String, Future<void>> _completionJobs = {};

  /// Increments to indicate that the download lists have been modified.
  double listsGeneration = 0;

  /// Removes and cancels an ongoing task.
  Future<void> _removeTask(int episodeId) async {
    ongoingEpisodeTasks.remove(episodeId);
    final taskId = episodeId.toString();
    await downloader.cancelTaskWithId(taskId);
    await downloader.database.deleteRecordWithId(taskId);
    notifyListeners();
  }

  /// Create download state. Foreground mode requires the assignment of [context]
  /// and updates [EpisodeState] with download status and notifies its listeners.
  /// Background mode updates the database directly and doesn't notify.
  /// [downloadsComplete] is signaled when all downloads are finished.
  ///
  /// Wait for [ready] before using.
  new() : _initializeOverride = null {
    ready = _init();
  }

  @visibleForTesting
  DownloadState.withInitializer(Future<void> Function() initializer)
      : _initializeOverride = initializer {
    ready = _init();
  }

  /// Seperate function to keep async functions ordered.
  Future<void> _init() async {
    final override = _initializeOverride;
    if (override != null) {
      await override();
      if (!_disposed) notifyListeners();
      return;
    }
    await downloader.ready;
    if (_disposed) return;
    _listenToUpdates();
    downloader.configureNotification(
      running: TaskNotification("Downloading episode", "{displayName}"),
      progressBar: true,
    );
    await downloader.start();
    if (_disposed) return;
    // Completed records can remain after an earlier persistence failure.
    final completed = await downloader.database.allRecordsWithStatus(.complete);
    if (_disposed) return;
    await TaskScheduler.runPool<TaskRecord, bool>(completed, (record) async {
      await _taskRecordListener(record);
      return true;
    }, concurrency: 2);
    if (_disposed) return;
    await _settingState.ready;
    if (_disposed) return;
    await _startNetworkListener();
    if (_disposed) return;
    await autoDelete();
    if (!_disposed) notifyListeners();
  }

  void _listenToUpdates() {
    _taskUpdateSubscription = downloader.updates.listen(_taskUpdateListener);
    _taskRecordSubscription = downloader.database.updates.listen(
      _taskRecordListener,
    );
  }

  Future<void> _taskUpdateListener(TaskUpdate update) async {
    final episodeId = int.parse(update.task.taskId);
    final EpisodeTask task;
    if (ongoingEpisodeTasks.containsKey(episodeId)) {
      task = ongoingEpisodeTasks[episodeId]!;
    } else {
      task = .fromDownloadTask(update.task as DownloadTask);
    }
    switch (update) {
      case TaskStatusUpdate _:
        ongoingEpisodeTasks[episodeId] = task.copyWith(
          status: update,
          pendingAction: false,
        );
      case TaskProgressUpdate _:
        ongoingEpisodeTasks[episodeId] = task.copyWith(progress: update);
    }
    notifyListeners();
  }

  Future<void> _taskRecordListener(TaskRecord record) async {
    try {
      if (record.status == .complete) {
        final existing = _completionJobs[record.taskId];
        if (existing != null) {
          await existing;
          return;
        }
        final work = TaskScheduler.synchronized(
          'download_complete_${record.taskId}',
          () => _onDownloadFinished(record.task as DownloadTask),
        );
        _completionJobs[record.taskId] = work;
        try {
          await work;
        } finally {
          if (identical(_completionJobs[record.taskId], work)) {
            _completionJobs.remove(record.taskId);
          }
        }
      } else if (!background) {
        await _episodeState.cacheEpisodes([int.parse(record.taskId)]);
      }
    } catch (error, stackTrace) {
      developer.log(
        'Failed to process download record ${record.taskId}',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Saves the finished download before removing its task record.
  Future<void> _onDownloadFinished(DownloadTask downloadTask) async {
    final episodeId = int.parse(downloadTask.taskId);
    final file = File(await downloadTask.filePath());
    await finalizeDownloadedFile(
      file: file,
      probeDuration: (uri) async {
        final probePlayer = AudioPlayer();
        try {
          return await probePlayer.setUrl(uri.toString());
        } finally {
          await probePlayer.dispose();
        }
      },
      onProbeError: (error, stackTrace) => developer.log(
        'Could not determine downloaded audio duration',
        error: error,
        stackTrace: stackTrace,
      ),
      persist: (uri, size, duration) async {
        if (!background) {
          await _episodeState.cacheEpisodes([episodeId]);
          await _episodeState.setDownloaded(
            episodeId,
            mediaId: uri.toString(),
            size: size,
            duration: duration?.inSeconds,
          );
        } else {
          await _dbHelper.setDownloaded(
            episodeId,
            mediaId: uri.toString(),
            size: size,
            duration: duration?.inSeconds,
          );
        }
      },
      removeTask: () => _removeTask(episodeId),
    );
  }

  late Future<void> ready;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    final cancellations = <Future<void>>[
      if (_taskUpdateSubscription != null) _taskUpdateSubscription!.cancel(),
      if (_taskRecordSubscription != null) _taskRecordSubscription!.cancel(),
      if (_connectivityStream != null) _connectivityStream!.cancel(),
    ];
    unawaited(Future.wait(cancellations).then<void>((_) {}).catchError(
      (Object error, StackTrace stackTrace) => developer.log(
        'Failed to cancel download subscriptions',
        error: error,
        stackTrace: stackTrace,
      ),
    ));
    super.dispose();
  }

  /// Starts the downloads, prompting the user if on mobile data and
  /// auto download on mobile data setting is disabled.
  /// If accepted enables mobile data downloading until all downloads
  /// are finished or app restarts.
  Future<bool> manualDownload(
    BuildContext context,
    List<int> episodeIds,
  ) async {
    final s = context.s;
    final forbidden = await _isConnectionForbidden();
    var showWarning = _settingState.downloadAskOnForbidden.get() && forbidden;
    bool downloadWarningApproved = false;
    if (showWarning && context.mounted) {
      await generalDialog(
        context,
        title: Text(s.cellularConfirm),
        content: Text(s.cellularConfirmDes),
        actions: <Widget>[
          TextButton(
            onPressed: Navigator.of(context).pop,
            child: Text(
              s.cancel,
              style: TextStyle(color: context.colorScheme.onSecondaryContainer),
            ),
          ),
          TextButton(
            onPressed: () {
              downloadWarningApproved = true;
              Navigator.of(context).pop();
            },
            child: Text(s.confirm, style: TextStyle(color: context.error)),
          ),
        ],
      );
    }
    if (showWarning && !context.mounted) return false;
    if (downloadWarningApproved || !showWarning) {
      for (var episodeId in episodeIds) {
        await download(_episodeState[episodeId]);
      }
      if (context.mounted) {
        Fluttertoast.showToast(
          msg: context.s.downloadStart,
          gravity: ToastGravity.BOTTOM,
        );
      }
      return true;
    } else {
      return false;
    }
  }

  /// Starts download according to auto download preferences.
  Future<void> autoDownload(EpisodeBrief episode) async {
    if (_settingState.autoDownload.get()) {
      await download(episode);
    }
    final forbidden = await _isConnectionForbidden();
    var pause = !_settingState.autoDownloadOnForbidden.get() && forbidden;
    if (pause) {
      await Future.delayed(Duration(seconds: 1));
      await pauseDownload(episode.id);
    }
  }

  /// Starts the download of an episode.
  Future<void> download(EpisodeBrief episode) async {
    if (!episode.isDownloaded && !ongoingEpisodeTasks.containsKey(episode.id)) {
      final dir = _settingState.downloadStoragePath.get();
      final episodeTask = await EpisodeTask.newTask(episode, dir);
      final started = await downloader.enqueue(episodeTask.downloadTask);
      if (started) {
        ongoingEpisodeTasks[episode.id] = episodeTask;
      }
    }
  }

  Future<void> removeDownload(int episodeId) async {
    if (ongoingEpisodeTasks.containsKey(episodeId)) {
      await removeOngoingDownload(episodeId);
    } else {
      await removeCompletedDownload(episodeId);
    }
  }

  /// Cancels and removes a currently ongoing download.
  Future<void> removeOngoingDownload(int episodeId) async {
    if (ongoingEpisodeTasks.containsKey(episodeId)) {
      final task = ongoingEpisodeTasks[episodeId]!;
      if (task.pendingAction != true) {
        await _removeTask(episodeId);
      }
    }
  }

  /// Removes a completed download and unmarks the episode.
  Future<void> removeCompletedDownload(int episodeId) async {
    final EpisodeBrief episode;
    if (background) {
      final episodes = await _dbHelper.getEpisodes(episodeIds: [episodeId]);
      if (episodes.isEmpty) return;
      episode = episodes.first;
    } else {
      final missing = await _episodeState.cacheEpisodes([episodeId]);
      if (missing.isNotEmpty) return;
      episode = _episodeState[episodeId];
    }
    await deleteDownloadedFile(
      mediaId: episode.mediaId,
      unmark: () => background
          ? _dbHelper.unsetDownloaded(episodeId, enclosureUrl: episode.enclosureUrl)
          : _episodeState.unsetDownloaded(episodeId),
    );
  }

  /// Removes a download missing from the database.
  Future<void> removeDanglingDownload(String uri) async {
    final file = Uri.parse(uri).toFile();
    if (await file.exists()) await file.delete();
  }

  /// Returns the uris of all downloaded files.
  Future<Set<String>> getAllFileUris() async =>
      (await Future.wait(
            ((await getExternalStorageDirectories()) ?? []).map(
              (dir) => dir.list().toList(),
            ),
          ))
          .expand((e) => e)
          .whereType<File>()
          .map((file) => Uri.file(file.path).toString())
          .toSet();

  /// Retries an episode's failed download.
  Future<void> retryDownload(int episodeId) async {
    if (ongoingEpisodeTasks.containsKey(episodeId)) {
      final task = ongoingEpisodeTasks[episodeId]!;
      if (task.pendingAction != true) {
        await _removeTask(episodeId);
        ongoingEpisodeTasks[episodeId] = task.copyWith(pendingAction: true);
        await downloader.enqueue(task.downloadTask);
      }
    }
  }

  /// Pauses an episode's ongoing download.
  Future<void> pauseDownload(int episodeId) async {
    if (ongoingEpisodeTasks.containsKey(episodeId)) {
      final task = ongoingEpisodeTasks[episodeId]!;
      if (task.pendingAction != true) {
        ongoingEpisodeTasks[episodeId] = task.copyWith(pendingAction: true);
        await downloader.pause(task.downloadTask);
      }
    }
  }

  /// Resumes an episode's ongoing download.
  Future<void> resumeDownload(int episodeId) async {
    if (ongoingEpisodeTasks.containsKey(episodeId)) {
      final task = ongoingEpisodeTasks[episodeId]!;
      if (task.pendingAction != true) {
        ongoingEpisodeTasks[episodeId] = task.copyWith(pendingAction: true);
        await downloader.resume(task.downloadTask);
      }
    }
  }

  /// Pauses all active/queued downloads in [episodeIds].
  Future<void> batchPauseDownloads(Iterable<int> episodeIds) =>
      TaskScheduler.synchronized('download_ops', () async {
        for (final episodeId in episodeIds.toList()) {
          if (ongoingEpisodeTasks[episodeId]?.isActive == true) {
            await pauseDownload(episodeId);
          }
        }
        notifyListeners();
      });

  /// Resumes paused downloads and retries failed/canceled downloads in [episodeIds].
  Future<void> batchResumeDownloads(Iterable<int> episodeIds) =>
      TaskScheduler.synchronized('download_ops', () async {
        for (final episodeId in episodeIds.toList()) {
          final task = ongoingEpisodeTasks[episodeId];
          if (task == null) continue;
          if (task.status?.status == .paused) {
            await resumeDownload(episodeId);
          } else if (task.isResumable) {
            await retryDownload(episodeId);
          }
        }
        notifyListeners();
      });

  /// Cancels ongoing downloads or deletes completed files for all [episodeIds].
  Future<void> batchRemoveDownloads(Iterable<int> episodeIds) =>
      TaskScheduler.synchronized('download_ops', () async {
        for (final episodeId in episodeIds.toList()) {
          await removeDownload(episodeId);
        }
        notifyListeners();
      });

  /// Deletes old downloads.
  /// Uses dbHelper directly as caching is done during removal if needed.
  Future<void> autoDelete() =>
      TaskScheduler.synchronized('download_ops', () async {
        developer.log("Start to auto delete outdated episodes");
    var deleteAfterTime = _settingState.autoDeleteAfterTime.get();
    final deletePlayed = _settingState.autoDeleteAfterPlayed.get();
    final deleteIfLargerThan = _settingState.autoDeleteOldestIfTotalAbove.get();
    Set<EpisodeBrief> episodes = {};
    if (deleteAfterTime > Duration.zero) {
      var deadline = DateTime.now()
          .subtract(deleteAfterTime)
          .millisecondsSinceEpoch;
      episodes.addAll(
        await _dbHelper.getEpisodes(
          rangeParameters: [Sorter.downloadDate],
          rangeDelimiters: [(-1, deadline)],
          filterDownloaded: true,
        ),
      );
    }
    if (deletePlayed) {
      episodes.addAll(
        await _dbHelper.getEpisodes(filterPlayed: true, filterDownloaded: true),
      );
    }
    if (deleteIfLargerThan > 0) {
      final dir = Directory(_settingState.downloadStoragePath.get());
      if (await dir.exists()) {
        final size = await directoryFileSize(dir);
        final scheduledBytes = episodes.fold<int>(
          0,
          (sum, episode) => sum + (episode.enclosureSize > 0 ? episode.enclosureSize : 0),
        );
        if (size - scheduledBytes > deleteIfLargerThan) {
          final oldDownloads = await _dbHelper.getEpisodes(
            filterDownloaded: true,
            sortBy: .downloadDate,
            sortOrder: .asc,
          );
          episodes.addAll(selectAdditionalDownloads(
            alreadySelected: episodes,
            oldestFirst: oldDownloads,
            totalBytes: size,
            limitBytes: deleteIfLargerThan,
            idOf: (episode) => episode.id,
            sizeOf: (episode) => episode.enclosureSize,
          ));
        }
      }
    }
    var deletedCount = 0;
    for (final episode in episodes) {
      try {
        await removeCompletedDownload(episode.id);
        deletedCount++;
      } catch (error, stackTrace) {
        developer.log(
          'Could not auto delete download ${episode.id}',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    developer.log("Auto deleted $deletedCount episodes");
      });

  /// Listens to network changes to pause or unpause downloads.
  Future<void> _startNetworkListener() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (_disposed) return;
    await _checkConnectivityCallback(connectivity);
    if (_disposed) return;
    _connectivityStream = Connectivity().onConnectivityChanged
        .distinct()
        .listen(_checkConnectivityCallback);
  }

  Future<bool> _isConnectionForbidden([
    List<ConnectivityResult>? connectivity,
  ]) async {
    connectivity ??= await Connectivity().checkConnectivity();
    final forbiddenSet = _settingState.forbiddenDownloadConnections.get();
    return connectivity.any((c) => forbiddenSet.contains(c));
  }

  /// Pauses and unpauses downloads based on network state.
  Future<void> _checkConnectivityCallback(
    List<ConnectivityResult> connectivity,
  ) async {
    if (_disposed) return;
    final pauseAndResume = _settingState.pauseDownloadOnForbiddenConnected
        .get();
    if (pauseAndResume) {
      final forbidden = await _isConnectionForbidden(connectivity);
      if (forbidden) {
        await downloader.pauseAll();
      } else {
        await downloader.resumeAll();
      }
    }
  }
}
