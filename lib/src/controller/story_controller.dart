import 'package:flutter/foundation.dart';

/// Programmatic control for a [StoryViewer].
///
/// Attach the same instance to [StoryViewer.controller] and call [pause],
/// [resume], [next], [previous] from the host app (for example after a
/// pushed route is popped).
class StoryController extends ChangeNotifier {
  VoidCallback? _pause;
  VoidCallback? _resume;
  VoidCallback? _next;
  VoidCallback? _previous;
  VoidCallback? _close;

  /// Whether the viewer is currently paused (hold-to-pause, drag, or CTA).
  bool get isPaused => _paused;
  bool _paused = false;

  /// Pauses the timer and any playing video.
  void pause() => _pause?.call();

  /// Resumes the timer and video from the current progress.
  void resume() => _resume?.call();

  /// Advances to the next media slide or the next story.
  void next() => _next?.call();

  /// Goes back to the previous media slide or the previous story.
  void previous() => _previous?.call();

  /// Closes the viewer (equivalent to the close button).
  void close() => _close?.call();

  /// Called by [StoryViewer] to wire the callbacks. Do not call from app code.
  void attach({
    required VoidCallback pause,
    required VoidCallback resume,
    required VoidCallback next,
    required VoidCallback previous,
    required VoidCallback close,
  }) {
    _pause = pause;
    _resume = resume;
    _next = next;
    _previous = previous;
    _close = close;
  }

  /// Called by [StoryViewer] when it is disposed.
  void detach() {
    _pause = null;
    _resume = null;
    _next = null;
    _previous = null;
    _close = null;
  }

  /// Called by [StoryViewer] to keep [isPaused] in sync.
  void setPaused(bool value) {
    if (_paused == value) return;
    _paused = value;
    notifyListeners();
  }
}
