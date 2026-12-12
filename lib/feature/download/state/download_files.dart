import 'dart:io';

/// Persists a completed file before removing the downloader's tracking record.
/// Metadata probing is optional: unsupported audio must remain downloadable.
Future<void> finalizeDownloadedFile({
  required File file,
  required Future<Duration?> Function(Uri uri) probeDuration,
  required Future<void> Function(Uri uri, int size, Duration? duration) persist,
  required Future<void> Function() removeTask,
  void Function(Object error, StackTrace stackTrace)? onProbeError,
}) async {
  final stat = await file.stat();
  if (stat.type != FileSystemEntityType.file) {
    throw FileSystemException('Downloaded file is not available', file.path);
  }
  final uri = Uri.file(file.path);
  Duration? duration;
  try {
    duration = await probeDuration(uri);
  } catch (error, stackTrace) {
    onProbeError?.call(error, stackTrace);
  }
  await persist(uri, stat.size, duration);
  await removeTask();
}

/// Removes a local file before clearing its downloaded status. An unavailable
/// or unsupported URI must not silently discard its saved location.
Future<void> deleteDownloadedFile({
  required String mediaId,
  required Future<void> Function() unmark,
}) async {
  final uri = Uri.parse(mediaId);
  if (!uri.isScheme('file')) {
    throw UnsupportedError('Cannot delete a non-file download URI');
  }
  final file = File.fromUri(uri);
  try {
    await file.delete();
  } on FileSystemException catch (error) {
    if (error.osError?.errorCode != 2 && error.osError?.errorCode != 20) {
      rethrow;
    }
  }
  await unmark();
}
