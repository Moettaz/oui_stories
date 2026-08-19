/// Helpers for Facebook video, watch, and reel URLs.
abstract final class FacebookLink {
  /// Returns true when [url] points at Facebook.
  static bool isFacebook(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? url.toLowerCase();
    return host.contains('facebook.com') || host.contains('fb.watch');
  }

  /// Normalizes mobile / web hosts to `www.facebook.com`.
  static String canonicalUrl(String url) {
    return url
        .replaceAll('m.facebook.com', 'www.facebook.com')
        .replaceAll('web.facebook.com', 'www.facebook.com');
  }

  /// Extracts a numeric video id when the URL contains `/videos/`, `/reel/`,
  /// or `/watch/?v=`.
  static String? videoId(String url) {
    final processed = canonicalUrl(url);
    final patterns = <RegExp>[
      RegExp(r'/videos/(\d+)'),
      RegExp(r'/reel/(\d+)'),
      RegExp(r'[?&]v=(\d+)'),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(processed);
      if (match != null) return match.group(1);
    }
    return null;
  }

  /// Facebook plugin embed URL for a video page.
  ///
  /// Throws [ArgumentError] when the URL is not a Facebook video.
  static String embedUrl(String url) {
    if (!isFacebook(url)) {
      throw ArgumentError.value(url, 'url', 'Not a valid Facebook URL');
    }
    final processed = canonicalUrl(url);
    if (videoId(processed) == null) {
      throw ArgumentError.value(url, 'url', 'Could not extract a video id');
    }
    return Uri.https(
      'www.facebook.com',
      '/plugins/video.php',
      {
        'href': processed,
        'show_text': 'false',
        't': '0',
        'allowfullscreen': 'true',
        'autoplay': 'true',
      },
    ).toString();
  }
}
