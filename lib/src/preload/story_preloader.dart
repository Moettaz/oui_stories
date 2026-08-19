import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../models/story.dart';
import '../models/story_media.dart';
import '../models/story_media_kind.dart';
import '../utils/url_cleaner.dart';

/// Preloads images and native videos so the viewer opens instantly.
///
/// YouTube and Facebook slides are skipped: they live in a WebView and cannot
/// be warmed up with [VideoPlayerController].
///
/// Keep a single instance (for example in a `GetxService` or a provider) and
/// call [preload] when the home feed arrives. Call [disposeAll] when leaving
/// the screen that owns the stories.
class StoryPreloader {
  /// Creates a preloader. Safe to instantiate once and reuse.
  StoryPreloader();

  final Map<String, VideoPlayerController> _videos = {};
  final Set<String> _images = {};
  final Set<String> _inFlight = {};
  final Set<String> _failed = {};

  /// Warm up every slide in [stories].
  ///
  /// Pass [context] to precache images into Flutter's image cache.
  Future<void> preload(List<Story> stories, {BuildContext? context}) async {
    for (final story in stories) {
      for (final media in story.media) {
        await preloadMedia(media, context: context);
      }
    }
  }

  /// Warm up a single slide.
  Future<void> preloadMedia(StoryMedia media, {BuildContext? context}) async {
    if (media.kind.isEmbedded) return;

    final url = cleanMediaUrl(media.url);
    if (url.isEmpty || _inFlight.contains(url) || _failed.contains(url)) {
      return;
    }

    _inFlight.add(url);
    try {
      if (media.kind == StoryMediaKind.image) {
        if (context != null && context.mounted && !_images.contains(url)) {
          await precacheImage(CachedNetworkImageProvider(url), context);
          _images.add(url);
        }
      } else if (media.kind == StoryMediaKind.video) {
        await _preloadVideo(url);
      }
    } catch (_) {
      _failed.add(url);
    } finally {
      _inFlight.remove(url);
    }
  }

  Future<void> _preloadVideo(String url) async {
    if (_videos.containsKey(url)) return;

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: const {
        'User-Agent':
            'Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X) AppleWebKit/605.1.15',
        'Accept': '*/*',
      },
      videoPlayerOptions: VideoPlayerOptions(
        allowBackgroundPlayback: false,
        mixWithOthers: false,
      ),
    );

    try {
      await controller.initialize().timeout(const Duration(seconds: 10));
      if (controller.value.isInitialized && !controller.value.hasError) {
        _videos[url] = controller;
      } else {
        _failed.add(url);
        await controller.dispose();
      }
    } catch (_) {
      _failed.add(url);
      await controller.dispose();
    }
  }

  /// Returns a still-valid preloaded controller, or null.
  ///
  /// The controller stays in the cache so the next open can reuse it. The
  /// viewer must pause + seek to zero instead of disposing it.
  VideoPlayerController? getVideo(String url) {
    final cleaned = cleanMediaUrl(url);
    final controller = _videos[cleaned];
    if (controller == null) return null;
    try {
      if (controller.value.isInitialized && !controller.value.hasError) {
        return controller;
      }
    } catch (_) {
      // Controller was disposed elsewhere.
    }
    _videos.remove(cleaned);
    return null;
  }

  /// Whether [url] was already precached as an image.
  bool isImageReady(String url) => _images.contains(cleanMediaUrl(url));

  /// Releases every cached controller. Call from the host screen's dispose.
  Future<void> disposeAll() async {
    for (final controller in _videos.values) {
      try {
        await controller.dispose();
      } catch (_) {}
    }
    _videos.clear();
    _images.clear();
    _inFlight.clear();
    _failed.clear();
  }
}
