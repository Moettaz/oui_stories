import 'package:flutter/foundation.dart';

import '../utils/url_cleaner.dart';
import 'story_action.dart';
import 'story_media_kind.dart';

/// A single slide inside a [Story] (image, video, YouTube, or Facebook).
@immutable
class StoryMedia {
  /// Creates a slide.
  ///
  /// Prefer the named constructors [StoryMedia.image], [StoryMedia.video],
  /// [StoryMedia.youtube], and [StoryMedia.facebook] when the kind is known.
  const StoryMedia({
    required this.url,
    required this.kind,
    this.duration = const Duration(seconds: 5),
    this.action,
    this.thumbnailUrl,
    this.originalName,
  });

  /// Image slide.
  factory StoryMedia.image(
    String url, {
    Duration duration = const Duration(seconds: 5),
    StoryAction? action,
    String? thumbnailUrl,
  }) {
    return StoryMedia(
      url: url,
      kind: StoryMediaKind.image,
      duration: duration,
      action: action,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// Direct video file slide (mp4, mov, m3u8, …).
  factory StoryMedia.video(
    String url, {
    Duration duration = const Duration(seconds: 15),
    StoryAction? action,
    String? thumbnailUrl,
  }) {
    return StoryMedia(
      url: url,
      kind: StoryMediaKind.video,
      duration: duration,
      action: action,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// YouTube slide. Pass a watch, share, shorts, or embed URL.
  factory StoryMedia.youtube(
    String url, {
    Duration duration = const Duration(seconds: 15),
    StoryAction? action,
    String? thumbnailUrl,
  }) {
    return StoryMedia(
      url: url,
      kind: StoryMediaKind.youtube,
      duration: duration,
      action: action,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// Facebook video / reel slide.
  factory StoryMedia.facebook(
    String url, {
    Duration duration = const Duration(seconds: 15),
    StoryAction? action,
    String? thumbnailUrl,
  }) {
    return StoryMedia(
      url: url,
      kind: StoryMediaKind.facebook,
      duration: duration,
      action: action,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// Media URL. For YouTube this can be any public watch / share / embed link.
  final String url;

  /// How this slide should be rendered.
  final StoryMediaKind kind;

  /// How long the slide stays on screen before advancing.
  final Duration duration;

  /// Optional CTA for this slide. Overrides the parent story action.
  final StoryAction? action;

  /// Optional poster / preview image.
  final String? thumbnailUrl;

  /// Original file name from the backend, if any.
  final String? originalName;

  /// URL after scheme / double-slash cleanup.
  String get cleanedUrl => cleanMediaUrl(url);

  /// Builds a slide from a JSON map.
  ///
  /// Accepts both `{type, url}` and `{media_type, media_url}` field names,
  /// plus `action_type` / `related_id` / `action_data` for CTAs.
  factory StoryMedia.fromMap(Map<String, dynamic> map) {
    final rawUrl =
        (map['media_url'] ?? map['url'] ?? map['video_url'] ?? '').toString();
    final rawType = (map['media_type'] ?? map['type'] ?? '').toString();
    final thumbnail = map['thumbnail']?.toString() ??
        map['thumbnail_url']?.toString() ??
        map['original_name']?.toString();

    final rawDuration = map['duration'];
    final duration = parseStoryDuration(
      rawDuration is int
          ? rawDuration
          : int.tryParse(rawDuration?.toString() ?? '') ?? 0,
    );

    StoryAction? action;
    final actionType = map['action_type']?.toString();
    if (actionType != null &&
        actionType.isNotEmpty &&
        actionType.toLowerCase() != 'none') {
      action = StoryAction.fromMap(map);
    }

    return StoryMedia(
      url: rawUrl,
      kind: StoryMediaKindDetect.fromUrl(rawUrl, type: rawType),
      duration: duration,
      action: action,
      thumbnailUrl: thumbnail,
      originalName: map['original_name']?.toString(),
    );
  }

  /// Serializes this slide to a JSON-friendly map.
  Map<String, dynamic> toMap() {
    return {
      'type': kind.name,
      'url': url,
      'duration': duration.inMilliseconds,
      'thumbnail': thumbnailUrl,
      'original_name': originalName,
      if (action != null) ...action!.toMap(),
    };
  }

  @override
  String toString() => 'StoryMedia(${kind.name}, $url)';
}
