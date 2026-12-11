import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';

import 'memory_scheduler.dart';

/// Centralized task dispatcher providing shared HTTP pooling,
/// bounded concurrency, re-entrancy coalescing, and per-key async mutex locks.
class TaskScheduler {
  TaskScheduler._();

  static final Dio http = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  static final Map<String, Future<void>> _locks = {};
  static final Map<String, Future<dynamic>> _inFlight = {};

  /// Serializes async operations sharing [key] to prevent race conditions.
  static Future<T> synchronized<T>(
    String key,
    Future<T> Function() action,
  ) async {
    final prev = _locks[key] ?? Future<void>.value();
    final completer = Completer<void>();
    _locks[key] = completer.future;
    await prev.catchError((_) {});
    try {
      return await action();
    } finally {
      completer.complete();
      if (identical(_locks[key], completer.future)) {
        _locks.remove(key);
      }
    }
  }

  /// Coalesces concurrent calls with the same [key] into a single in-flight execution.
  static Future<T> coalesce<T>(String key, Future<T> Function() action) {
    final existing = _inFlight[key];
    if (existing != null) return existing as Future<T>;
    // Do not return the removed Future from whenComplete: awaiting that same
    // Future from its own completion callback would leave it pending forever.
    final future = action().whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = future;
    return future;
  }

  /// Runs [task] over [items] with at most [concurrency] parallel workers, preserving order.
  static Future<List<R>> runPool<T, R>(
    Iterable<T> items,
    Future<R> Function(T item) task, {
    int concurrency = 4,
  }) async {
    final list = items.toList(growable: false);
    if (list.isEmpty) return <R>[];
    final results = List<R?>.filled(list.length, null);
    var nextIndex = 0;
    final effectiveConcurrency = MemoryScheduler.inBackground
        ? math.min(2, concurrency)
        : concurrency;
    final workerCount = math.min(
      math.max(1, effectiveConcurrency),
      list.length,
    );

    Future<void> worker() async {
      while (nextIndex < list.length) {
        final i = nextIndex++;
        results[i] = await task(list[i]);
      }
    }

    await Future.wait(List.generate(workerCount, (_) => worker()));
    return results.cast<R>();
  }
}
