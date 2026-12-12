import 'dart:convert';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:equatable/equatable.dart';
import 'package:path/path.dart' as path;

import '../../episode/state/episode_brief.dart';

part "episode_task.g.dart";

String _truncateUtf8(String text, int maxBytes) {
  final result = StringBuffer();
  var length = 0;
  for (final rune in text.runes) {
    final character = String.fromCharCode(rune);
    final characterBytes = utf8.encode(character).length;
    if (length + characterBytes > maxBytes) break;
    result.write(character);
    length += characterBytes;
  }
  return result.toString();
}

@CopyWith()
class EpisodeTask({
  /// Database episode id.
  required final int episodeId,

  /// [FileDownloader] task.
  required final DownloadTask downloadTask,

  /// Download status.
  required final TaskStatusUpdate? status,

  /// Download progress.
  required final TaskProgressUpdate? progress,

  /// Signals that a request has been sent to the downloader
  /// and the answer is pending.
  required final bool pendingAction,
}) with Equatable {
  /// [FileDownloader] download task id.
  late final String taskId = episodeId.toString();

  bool get isActive => const {
    null,
    TaskStatus.enqueued,
    TaskStatus.running,
    TaskStatus.waitingToRetry,
  }.contains(status?.status);

  bool get isResumable => const {
    TaskStatus.paused,
    TaskStatus.failed,
    TaskStatus.canceled,
    TaskStatus.notFound,
  }.contains(status?.status);

  new fromDownloadTask(DownloadTask downloadTask)
    : this(
        episodeId: int.parse(downloadTask.taskId),
        downloadTask: downloadTask,
        status: null,
        progress: null,
        pendingAction: false,
      );

  static Future<EpisodeTask> newTask(
    EpisodeBrief episode,
    String downloadStoragePath,
  ) async {
    final sanitize = RegExp(r'[\\/:*?"<>|\x00-\x1f]');
    var safePodcastTitle = episode.podcastTitle
        .replaceAll(sanitize, '_')
        .trim();
    if (safePodcastTitle.isEmpty ||
        safePodcastTitle == '.' ||
        safePodcastTitle == '..') {
      safePodcastTitle = 'podcast';
    }
    safePodcastTitle = _truncateUtf8(safePodcastTitle, 180);
    final localPath = path.join(downloadStoragePath, safePodcastTitle);
    final saveDir = Directory(localPath);
    if (!(await saveDir.exists())) await saveDir.create(recursive: true);
    final dateFull = DateTime.now().toIso8601String().replaceAll(':', '-');
    var cleanTitle = episode.title.replaceAll(sanitize, '_').trim();
    if (cleanTitle.isEmpty) cleanTitle = 'episode';
    final lastSeg = episode.enclosureUrl.split('/').last.split('?').first;
    final rawExt = lastSeg.contains('.') ? lastSeg.split('.').last : 'mp3';
    final extension = RegExp(r'^[a-zA-Z0-9]{1,10}$').hasMatch(rawExt)
        ? rawExt
        : 'mp3';
    final titleTail = " - $dateFull.$extension";
    cleanTitle = _truncateUtf8(cleanTitle, 200 - utf8.encode(titleTail).length);
    if (cleanTitle.isEmpty) cleanTitle = 'episode';
    final fileName = '$cleanTitle$titleTail';
    return EpisodeTask(
      episodeId: episode.id,
      downloadTask: DownloadTask(
        taskId: episode.id.toString(),
        url: episode.enclosureUrl,
        filename: fileName,
        directory: localPath,
        baseDirectory: .root,
        updates: .statusAndProgress,
        allowPause: true,
        displayName: "${episode.podcastTitle}: ${episode.title}",
      ),
      status: null,
      progress: null,
      pendingAction: false,
    );
  }

  @override
  List<Object?> get props => [
    taskId,
    episodeId,
    progress,
    status,
    pendingAction,
  ];
}
