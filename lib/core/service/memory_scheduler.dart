import 'package:material_ui/material_ui.dart';

/// Central memory and background power scheduler.
/// When the app enters the background (e.g., during background audio playback),
/// it keeps only essential audio/download state and aggressively trims caches
/// and non-essential UI updates to minimize RAM and battery usage.
class MemoryScheduler {
  MemoryScheduler._();

  static const int _fgMaxImages = 50;
  static const int _fgMaxBytes = 16 << 20; // 16 MB
  static const int _bgMaxImages = 5;
  static const int _bgMaxBytes = 1 << 20; // 1 MB

  static final ValueNotifier<bool> backgroundNotifier = ValueNotifier<bool>(
    false,
  );
  static bool get inBackground => backgroundNotifier.value;

  static final List<VoidCallback> _backgroundTrimmers = [];
  static final List<VoidCallback> _foregroundHooks = [];

  static VoidCallback register({
    VoidCallback? onTrim,
    VoidCallback? onForeground,
  }) {
    if (onTrim != null) _backgroundTrimmers.add(onTrim);
    if (onForeground != null) _foregroundHooks.add(onForeground);
    return () {
      if (onTrim != null) _backgroundTrimmers.remove(onTrim);
      if (onForeground != null) _foregroundHooks.remove(onForeground);
    };
  }

  static void onAppLifecycleChanged(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        enterBackground();
      case AppLifecycleState.resumed:
        enterForeground();
      case AppLifecycleState.inactive:
        break;
    }
  }

  static void enterBackground() {
    if (backgroundNotifier.value) return;
    backgroundNotifier.value = true;
    _trimImageCache(maxImages: _bgMaxImages, maxBytes: _bgMaxBytes);
    for (final trim in List<VoidCallback>.from(_backgroundTrimmers)) {
      trim();
    }
  }

  static void enterForeground() {
    if (!backgroundNotifier.value) return;
    backgroundNotifier.value = false;
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = _fgMaxImages;
    cache.maximumSizeBytes = _fgMaxBytes;
    for (final hook in List<VoidCallback>.from(_foregroundHooks)) {
      hook();
    }
  }

  static void onMemoryPressure() {
    _trimImageCache(
      maxImages: inBackground ? _bgMaxImages : _fgMaxImages,
      maxBytes: inBackground ? _bgMaxBytes : _fgMaxBytes,
    );
    for (final trim in List<VoidCallback>.from(_backgroundTrimmers)) {
      trim();
    }
  }

  static void _trimImageCache({required int maxImages, required int maxBytes}) {
    final cache = PaintingBinding.instance.imageCache;
    cache.clear();
    // Live images are still referenced by widgets. Removing their tracking
    // can decode a second copy while the first is still in use.
    cache.maximumSize = maxImages;
    cache.maximumSizeBytes = maxBytes;
  }
}
