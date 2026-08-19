/// Fixes common backend URL mistakes (missing scheme, `https:/` with one slash).
String cleanMediaUrl(String url) {
  var cleaned = url.trim();
  if (cleaned.isEmpty) return cleaned;

  // Collapse accidental duplicate slashes, then restore the scheme separator.
  cleaned = cleaned.replaceAll(RegExp(r'/+'), '/');

  if (cleaned.startsWith('https:/') && !cleaned.startsWith('https://')) {
    cleaned = cleaned.replaceFirst('https:/', 'https://');
  } else if (cleaned.startsWith('http:/') && !cleaned.startsWith('http://')) {
    cleaned = cleaned.replaceFirst('http:/', 'http://');
  } else if (!cleaned.startsWith('http://') &&
      !cleaned.startsWith('https://')) {
    cleaned = 'https://$cleaned';
  }

  return cleaned;
}

/// Converts a backend duration (seconds or milliseconds) into a [Duration].
///
/// Values below 1000 are treated as seconds. A minimum of 3 seconds is applied
/// so a story never closes immediately after opening.
Duration parseStoryDuration(
  int raw, {
  Duration minimum = const Duration(seconds: 3),
}) {
  if (raw <= 0) return const Duration(seconds: 5);
  final milliseconds = raw < 1000 ? raw * 1000 : raw;
  final duration = Duration(milliseconds: milliseconds);
  return duration < minimum ? minimum : duration;
}
