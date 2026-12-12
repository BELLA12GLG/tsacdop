import 'dart:io';

/// Sums real files with bounded concurrent stat calls and without following
/// links, so large directory trees do not need to be materialized in memory.
Future<int> directoryFileSize(Directory directory) async {
  var total = 0;
  final pending = <Future<FileStat>>[];

  Future<void> drain() async {
    for (final stat in await Future.wait(pending)) {
      if (stat.type == FileSystemEntityType.file && stat.size > 0) {
        total += stat.size;
      }
    }
    pending.clear();
  }

  await for (final entry in directory.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entry is File) {
      pending.add(entry.stat());
      if (pending.length >= 8) await drain();
    }
  }
  await drain();
  return total;
}

/// Chooses additional oldest downloads only after accounting for files already
/// scheduled for deletion by age or playback rules.
/// Entries with unknown or non-positive sizes are left untouched because their
/// contribution to the quota cannot be established reliably.
List<T> selectAdditionalDownloads<T, K extends Object>({
  required Iterable<T> alreadySelected,
  required Iterable<T> oldestFirst,
  required int totalBytes,
  required int limitBytes,
  required K Function(T) idOf,
  required int Function(T) sizeOf,
}) {
  if (limitBytes <= 0 || totalBytes <= limitBytes) return <T>[];
  final selectedIds = <K>{};
  var excess = totalBytes - limitBytes;
  for (final item in alreadySelected) {
    if (selectedIds.add(idOf(item))) {
      final size = sizeOf(item);
      if (size > 0) excess -= size;
    }
  }
  final additional = <T>[];
  for (final item in oldestFirst) {
    if (excess <= 0) break;
    if (!selectedIds.add(idOf(item))) continue;
    final size = sizeOf(item);
    if (size <= 0) continue;
    additional.add(item);
    excess -= size;
  }
  return additional;
}
