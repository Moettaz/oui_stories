import 'package:flutter/foundation.dart';

import '../utils/url_cleaner.dart';
import 'story_action.dart';
import 'story_media.dart';

/// One story ring: a title, thumbnail, seen state, and one or more media slides.
///
/// This is the package model. It is intentionally generic (no offer / category
/// / partner classes) so any app can use it. App-specific JSON is kept in
/// [extra] and can be read from [StoryAction.data].
@immutable
class Story {
  /// Creates a story group.
  const Story({
    required this.id,
    required this.title,
    required this.media,
    this.subtitle,
    this.thumbnailUrl,
    this.seen = false,
    this.action,
    this.link,
    this.extra,
  });

  /// Unique id from the backend.
  final String id;

  /// Display name shown on the tray and in the viewer header.
  final String title;

  /// Optional second line (offer title, category name, …).
  final String? subtitle;

  /// Avatar / ring thumbnail. Falls back to the first media thumbnail.
  final String? thumbnailUrl;

  /// Whether the current user has already opened this story.
  final bool seen;

  /// Ordered slides. A story with a single item is still a valid story.
  final List<StoryMedia> media;

  /// Story-level CTA used when the current slide has no [StoryMedia.action].
  final StoryAction? action;

  /// Optional weblink stored at story level.
  final String? link;

  /// App-specific leftover JSON (`offre`, `categorie`, `adult_content`, …).
  final Map<String, dynamic>? extra;

  /// First media URL, kept for older APIs that still expose `video_url`.
  String get videoUrl => media.isNotEmpty ? media.first.url : '';

  /// Duration of the first slide, in milliseconds.
  int get durationMs =>
      media.isNotEmpty ? media.first.duration.inMilliseconds : 5000;

  /// Thumbnail used by [StoryCircle], with fallbacks.
  String? get resolvedThumbnail =>
      thumbnailUrl ?? (media.isNotEmpty ? media.first.thumbnailUrl : null);

  /// Action that should be shown for [mediaIndex], preferring slide-level data.
  StoryAction? actionFor(int mediaIndex) {
    if (mediaIndex >= 0 && mediaIndex < media.length) {
      final slideAction = media[mediaIndex].action;
      if (slideAction != null && slideAction.isVisible) return slideAction;
    }
    if (action != null && action!.isVisible) return action;
    if (link != null && link!.isNotEmpty) {
      return StoryAction(type: 'link', url: link);
    }
    return null;
  }

  /// Copy with a new [seen] flag.
  Story copyWith({bool? seen, String? subtitle}) {
    return Story(
      id: id,
      title: title,
      subtitle: subtitle ?? this.subtitle,
      thumbnailUrl: thumbnailUrl,
      seen: seen ?? this.seen,
      media: media,
      action: action,
      link: link,
      extra: extra,
    );
  }

  /// Parses a story from a JSON map.
  ///
  /// Compatible with APIs that send either a single `video_url` or a list
  /// under `items` / `media_items`. Nested objects (`offre`, `categorie`,
  /// `partenaire`) are stored in [extra] and used to fill [subtitle].
  factory Story.fromMap(Map<String, dynamic> map) {
    final items = <StoryMedia>[];
    final rawItems = map['items'] ?? map['media_items'];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(StoryMedia.fromMap(item));
        } else if (item is Map<dynamic, dynamic>) {
          items.add(StoryMedia.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    if (items.isEmpty) {
      final videoUrl = (map['video_url'] ?? map['url'] ?? '').toString();
      if (videoUrl.isNotEmpty) {
        items.add(
          StoryMedia.fromMap({
            'url': videoUrl,
            'type': map['media_type'],
            'duration': map['duration'] ?? 5000,
            'action_type': map['action_type'],
            'related_id': map['related_id'],
            'action_data': map['action_data'],
            'link': map['link'],
            'thumbnail': map['thumbnail'] ?? map['thumbnail_url'],
          }),
        );
      }
    }

    final offre = map['offre'] is Map<dynamic, dynamic>
        ? Map<String, dynamic>.from(map['offre'] as Map<dynamic, dynamic>)
        : null;
    final categorie = map['categorie'] is Map<dynamic, dynamic>
        ? Map<String, dynamic>.from(map['categorie'] as Map<dynamic, dynamic>)
        : null;
    final partenaire = map['partenaire'] is Map<dynamic, dynamic>
        ? Map<String, dynamic>.from(map['partenaire'] as Map<dynamic, dynamic>)
        : null;

    String? subtitle;
    final actionType = (map['action_type'] ?? '').toString().toLowerCase();
    if (actionType == 'offre') {
      subtitle = offre?['titre']?.toString();
    } else if (actionType == 'categorie' || actionType == 'category') {
      subtitle = categorie?['nom']?.toString();
    } else if (actionType == 'partenaire' || actionType == 'fournisseur') {
      subtitle = partenaire?['nom']?.toString();
    }

    StoryAction? action;
    final rawActionType = map['action_type']?.toString();
    if (rawActionType != null && rawActionType.isNotEmpty) {
      action = StoryAction.fromMap({
        ...map,
        'related_id': map['related_id'] ??
            offre?['id'] ??
            categorie?['id'] ??
            partenaire?['id'],
      });
    }

    final extra = <String, dynamic>{};
    for (final key in [
      'start_date',
      'end_date',
      'status',
      'visible_to',
      'specific_societe_id',
      'created_at',
      'updated_at',
      'adult_content',
      'media_type',
      'offre',
      'categorie',
      'partenaire',
    ]) {
      if (map.containsKey(key)) extra[key] = map[key];
    }

    return Story(
      id: map['id']?.toString() ?? '',
      title: (map['title'] ?? '').toString(),
      subtitle: subtitle,
      thumbnailUrl: map['thumbnail']?.toString() ??
          map['thumbnail_url']?.toString() ??
          (items.isNotEmpty ? items.first.thumbnailUrl : null),
      seen: map['seen'] == true,
      media: items,
      action: action,
      link: map['link']?.toString(),
      extra: extra.isEmpty ? null : extra,
    );
  }

  /// Serializes this story to a JSON-friendly map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'thumbnail_url': thumbnailUrl,
      'seen': seen,
      'link': link,
      'media_items': media.map((item) => item.toMap()).toList(),
      if (action != null) ...action!.toMap(),
      if (extra != null) ...extra!,
    };
  }

  @override
  String toString() => 'Story($id, $title, ${media.length} slides)';
}

/// Parses a list of stories from a typical `{ "stories": [ ... ] }` payload.
List<Story> storiesFromResponse(Map<String, dynamic> json) {
  final raw = json['stories'];
  if (raw is! List) return const <Story>[];
  return raw
      .whereType<Map<dynamic, dynamic>>()
      .map((item) => Story.fromMap(Map<String, dynamic>.from(item)))
      .toList();
}

/// Convenience used by older single-url stories.
Story storyFromLegacyUrl({
  required String id,
  required String title,
  required String url,
  int duration = 5000,
  String? thumbnailUrl,
  bool seen = false,
  StoryAction? action,
}) {
  return Story(
    id: id,
    title: title,
    thumbnailUrl: thumbnailUrl,
    seen: seen,
    action: action,
    media: [
      StoryMedia.fromMap({
        'url': cleanMediaUrl(url),
        'duration': duration,
      }),
    ],
  );
}
