import '../utils/facebook_link.dart';
import '../utils/youtube_link.dart';

/// Kind of media shown on a single story slide.
enum StoryMediaKind {
  /// A still image (jpg, png, gif, webp, …).
  image,

  /// A direct video file (mp4, mov, m3u8, webm, …).
  video,

  /// A YouTube watch, share, shorts, or embed URL, played in a WebView.
  youtube,

  /// A Facebook video / reel / watch URL, played in a WebView.
  facebook,
}

/// Detects [StoryMediaKind] from an optional type string and a media URL.
extension StoryMediaKindDetect on StoryMediaKind {
  /// Returns true when this kind is rendered inside a WebView.
  bool get isEmbedded =>
      this == StoryMediaKind.youtube || this == StoryMediaKind.facebook;

  /// Infers the media kind from [url] and an optional backend [type] field.
  ///
  /// Known type values: `image`, `video`, `youtube`, `facebook`, `upload`.
  /// When [type] is missing or `upload`, the URL is inspected.
  static StoryMediaKind fromUrl(String url, {String? type}) {
    final normalized = type?.trim().toLowerCase();
    switch (normalized) {
      case 'image':
        return StoryMediaKind.image;
      case 'youtube':
        return StoryMediaKind.youtube;
      case 'facebook':
        return StoryMediaKind.facebook;
      case 'video':
        if (YoutubeLink.isYoutube(url)) return StoryMediaKind.youtube;
        if (FacebookLink.isFacebook(url)) return StoryMediaKind.facebook;
        return StoryMediaKind.video;
    }

    if (YoutubeLink.isYoutube(url)) return StoryMediaKind.youtube;
    if (FacebookLink.isFacebook(url)) return StoryMediaKind.facebook;
    if (_isImageUrl(url)) return StoryMediaKind.image;
    return StoryMediaKind.video;
  }

  static bool _isImageUrl(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.gif') ||
        path.endsWith('.webp') ||
        path.endsWith('.bmp') ||
        path.endsWith('.heic');
  }
}
