/// Helpers for YouTube watch, share, shorts, live, and embed URLs.
///
/// Accepts the common public formats:
/// * `https://www.youtube.com/watch?v=VIDEO_ID`
/// * `https://youtu.be/VIDEO_ID`
/// * `https://www.youtube.com/embed/VIDEO_ID`
/// * `https://www.youtube.com/shorts/VIDEO_ID`
/// * `https://m.youtube.com/watch?v=VIDEO_ID`
/// * `https://www.youtube.com/live/VIDEO_ID`
abstract final class YoutubeLink {
  /// Returns true when [url] points at YouTube (including `youtu.be`).
  static bool isYoutube(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? url.toLowerCase();
    return host.contains('youtube.com') || host.contains('youtu.be');
  }

  /// Extracts the 11-character video id, or null when the URL is invalid.
  static String? videoId(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) {
      // Bare ids are accepted so callers can pass either a URL or an id.
      return _looksLikeId(url.trim()) ? url.trim() : null;
    }

    final host = uri.host.toLowerCase();

    if (host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }

    if (!host.contains('youtube.com')) return null;

    final segments = uri.pathSegments;
    if (segments.isEmpty) return uri.queryParameters['v'];

    final first = segments.first;
    if (first == 'embed' ||
        first == 'shorts' ||
        first == 'live' ||
        first == 'v') {
      return segments.length > 1 ? segments[1] : null;
    }

    return uri.queryParameters['v'];
  }

  /// Builds a mobile-friendly embed URL suitable for a silent autoplay WebView.
  ///
  /// [mute] defaults to true because most mobile browsers block unmuted
  /// autoplay. Set [controls] to true if you want the native YouTube chrome.
  static String embedUrl(
    String urlOrId, {
    bool autoplay = true,
    bool mute = true,
    bool controls = false,
    bool modestBranding = true,
    bool relatedVideos = false,
  }) {
    final id = videoId(urlOrId);
    if (id == null || id.isEmpty) {
      throw ArgumentError.value(urlOrId, 'urlOrId', 'Not a valid YouTube URL');
    }

    final params = <String, String>{
      'autoplay': autoplay ? '1' : '0',
      'mute': mute ? '1' : '0',
      'playsinline': '1',
      'controls': controls ? '1' : '0',
      'modestbranding': modestBranding ? '1' : '0',
      'rel': relatedVideos ? '1' : '0',
      'enablejsapi': '1',
    };

    return Uri.https('www.youtube.com', '/embed/$id', params).toString();
  }

  /// Canonical watch URL for [videoId].
  static String watchUrl(String videoId) =>
      'https://www.youtube.com/watch?v=$videoId';

  /// Public thumbnail URL for [videoId].
  ///
  /// Qualities: `default`, `mqdefault`, `hqdefault`, `sddefault`, `maxresdefault`.
  static String thumbnailUrl(
    String videoId, {
    YoutubeThumbnailQuality quality = YoutubeThumbnailQuality.hq,
  }) {
    return 'https://img.youtube.com/vi/$videoId/${quality.fileName}';
  }

  static bool _looksLikeId(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(value);
}

/// YouTube thumbnail size presets.
enum YoutubeThumbnailQuality {
  /// 120x90
  small,

  /// 320x180
  medium,

  /// 480x360
  hq,

  /// 640x480
  sd,

  /// Original uploaded resolution (may 404 for some videos).
  max,
}

/// File name used by [YoutubeLink.thumbnailUrl].
extension YoutubeThumbnailQualityX on YoutubeThumbnailQuality {
  /// YouTube static thumbnail file name.
  String get fileName {
    switch (this) {
      case YoutubeThumbnailQuality.small:
        return 'default.jpg';
      case YoutubeThumbnailQuality.medium:
        return 'mqdefault.jpg';
      case YoutubeThumbnailQuality.hq:
        return 'hqdefault.jpg';
      case YoutubeThumbnailQuality.sd:
        return 'sddefault.jpg';
      case YoutubeThumbnailQuality.max:
        return 'maxresdefault.jpg';
    }
  }
}
