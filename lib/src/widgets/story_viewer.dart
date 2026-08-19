import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../controller/story_controller.dart';
import '../models/story.dart';
import '../models/story_action.dart';
import '../models/story_media.dart';
import '../models/story_media_kind.dart';
import '../preload/story_preloader.dart';
import '../style/story_style.dart';
import '../utils/facebook_link.dart';
import '../utils/youtube_link.dart';

/// Full-screen Instagram-style story player.
///
/// Gestures:
/// * tap the right third → next slide / next story
/// * tap the left third → previous slide / previous story
/// * hold → pause
/// * horizontal drag → jump between stories
/// * close button or [StoryController.close] → pop the route
///
/// The package never navigates to an offer, category, or URL. Handle that in
/// [onAction] so the widget stays reusable.
class StoryViewer extends StatefulWidget {
  /// Opens a viewer for [stories], starting at [initialIndex].
  const StoryViewer({
    super.key,
    required this.stories,
    this.initialIndex = 0,
    this.controller,
    this.preloader,
    this.style = const StoryStyle(),
    this.onSeen,
    this.onAction,
    this.onClose,
    this.onCompleted,
    this.onError,
    this.closeOnComplete = true,
  });

  /// Stories to play, in swipe order.
  final List<Story> stories;

  /// Index of the story that should open first.
  final int initialIndex;

  /// Optional external controller (pause / resume / next / previous).
  final StoryController? controller;

  /// Optional preloader used to reuse warmed-up [VideoPlayerController]s.
  final StoryPreloader? preloader;

  /// Colors, gradients, and CTA labels.
  final StoryStyle style;

  /// Fired once when a story is opened (including the first one).
  final void Function(Story story)? onSeen;

  /// Fired when the user taps the CTA. The viewer pauses until the returned
  /// [Future] completes, then resumes.
  final FutureOr<void> Function(
    Story story,
    StoryMedia media,
    StoryAction action,
  )? onAction;

  /// Fired when the viewer is closed by the user.
  final VoidCallback? onClose;

  /// Fired after the last slide of the last story finishes.
  final VoidCallback? onCompleted;

  /// Optional error sink. Failures are otherwise swallowed so the viewer
  /// can skip to the next slide.
  final void Function(Object error, StackTrace stackTrace)? onError;

  /// When true (default), the route is popped after [onCompleted].
  final bool closeOnComplete;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer>
    with SingleTickerProviderStateMixin {
  static const _httpHeaders = {
    'User-Agent':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 14_0 like Mac OS X) AppleWebKit/605.1.15',
    'Accept': '*/*',
  };

  late final AnimationController _progress;
  late int _storyIndex;
  int _mediaIndex = 0;
  bool _paused = false;
  bool _loading = true;
  bool _usingPreloaded = false;
  String _error = '';
  double _dragOffset = 0;

  VideoPlayerController? _video;
  WebViewController? _web;

  List<Story> get _stories => widget.stories;

  Story get _story => _stories[_storyIndex];

  List<StoryMedia> get _mediaItems => _story.media;

  StoryMedia get _media {
    if (_mediaItems.isEmpty) {
      return const StoryMedia(url: '', kind: StoryMediaKind.video);
    }
    return _mediaItems[_mediaIndex.clamp(0, _mediaItems.length - 1)];
  }

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_paused) {
          _goNextMedia();
        }
      });

    if (_stories.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
      return;
    }

    _storyIndex = widget.initialIndex.clamp(0, _stories.length - 1);
    widget.controller?.attach(
      pause: _pause,
      resume: _resume,
      next: _goNextMedia,
      previous: _goPreviousMedia,
      close: _close,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifySeen();
      _loadCurrent();
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    widget.controller?.detach();
    unawaited(_releaseVideo(disposeNonPreloaded: true));
    super.dispose();
  }

  void _report(Object error, StackTrace stack) {
    widget.onError?.call(error, stack);
  }

  void _notifySeen() {
    widget.onSeen?.call(_story);
  }

  Duration _slideDuration() {
    final duration = _media.duration;
    if (duration.inMilliseconds <= 0) return const Duration(seconds: 5);
    if (duration < const Duration(seconds: 3)) {
      return const Duration(seconds: 3);
    }
    return duration;
  }

  void _startProgress() {
    if (!mounted || _paused) return;
    _progress
      ..duration = _slideDuration()
      ..forward(from: _progress.value == 1 ? 0 : _progress.value);
  }

  void _pause() {
    if (_paused) return;
    _paused = true;
    widget.controller?.setPaused(true);
    _progress.stop();
    try {
      _video?.pause();
    } catch (e, s) {
      _report(e, s);
    }
    setState(() {});
  }

  void _resume() {
    if (!_paused) return;
    _paused = false;
    widget.controller?.setPaused(false);
    try {
      _video?.play();
    } catch (e, s) {
      _report(e, s);
    }
    _startProgress();
    setState(() {});
  }

  Future<void> _releaseVideo({required bool disposeNonPreloaded}) async {
    final controller = _video;
    _video = null;
    if (controller == null) return;
    try {
      await controller.pause();
      await controller.seekTo(Duration.zero);
      if (!_usingPreloaded && disposeNonPreloaded) {
        await controller.dispose();
      }
    } catch (e, s) {
      _report(e, s);
    }
    _usingPreloaded = false;
  }

  Future<void> _loadCurrent() async {
    if (!mounted) return;
    _progress
      ..stop()
      ..value = 0;
    _web = null;
    await _releaseVideo(disposeNonPreloaded: true);

    if (_mediaItems.isEmpty) {
      _goNextStory();
      return;
    }

    setState(() {
      _loading = true;
      _error = '';
    });

    switch (_media.kind) {
      case StoryMediaKind.image:
        _loadImage();
        break;
      case StoryMediaKind.video:
        await _loadVideo();
        break;
      case StoryMediaKind.youtube:
        _loadYoutube();
        break;
      case StoryMediaKind.facebook:
        _loadFacebook();
        break;
    }
  }

  void _loadImage() {
    if (!mounted) return;
    setState(() => _loading = false);
    _startProgress();
  }

  Future<void> _loadVideo() async {
    final url = _media.cleanedUrl;
    final preloaded = widget.preloader?.getVideo(url);

    if (preloaded != null) {
      _video = preloaded;
      _usingPreloaded = true;
      try {
        await preloaded.seekTo(Duration.zero);
        await preloaded.play();
        if (!mounted) return;
        setState(() => _loading = false);
        _startProgress();
        return;
      } catch (e, s) {
        _report(e, s);
      }
    }

    _usingPreloaded = false;
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: _httpHeaders,
      videoPlayerOptions: VideoPlayerOptions(
        allowBackgroundPlayback: false,
        mixWithOthers: false,
      ),
    );
    _video = controller;

    try {
      await controller.initialize();
      if (controller.value.hasError) {
        throw StateError(controller.value.errorDescription ?? 'video error');
      }
      await controller.play();
      if (!mounted) return;
      setState(() => _loading = false);
      _startProgress();
    } catch (e, s) {
      _report(e, s);
      if (_isRangeError(e)) {
        _goNextMedia();
        return;
      }
      if (mounted) {
        setState(() {
          _error = widget.style.unavailableLabel;
          _loading = false;
        });
      }
    }
  }

  bool _isRangeError(Object error) {
    final text = error.toString();
    return text.contains('byte range') ||
        text.contains('CoreMediaErrorDomain') ||
        text.contains('-12939');
  }

  void _loadYoutube() {
    try {
      final embed = YoutubeLink.embedUrl(_media.url);
      _attachWebView(embed);
    } catch (e, s) {
      _report(e, s);
      setState(() {
        _error = widget.style.unavailableLabel;
        _loading = false;
      });
    }
  }

  void _loadFacebook() {
    try {
      final embed = FacebookLink.embedUrl(_media.url);
      _attachWebView(embed);
    } catch (e, s) {
      _report(e, s);
      setState(() {
        _error = widget.style.unavailableLabel;
        _loading = false;
      });
    }
  }

  void _attachWebView(String embedUrl) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(widget.style.backgroundColor)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _loading = false);
            _startProgress();
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            setState(() {
              _error = widget.style.unavailableLabel;
              _loading = false;
            });
            _report(
              StateError(error.description),
              StackTrace.current,
            );
          },
        ),
      )
      ..loadRequest(Uri.parse(embedUrl));
    _web = controller;
  }

  void _goNextMedia() {
    if (_mediaIndex < _mediaItems.length - 1) {
      setState(() => _mediaIndex++);
      unawaited(_loadCurrent());
      return;
    }
    _goNextStory();
  }

  void _goPreviousMedia() {
    if (_mediaIndex > 0) {
      setState(() => _mediaIndex--);
      unawaited(_loadCurrent());
      return;
    }
    _goPreviousStory();
  }

  void _goNextStory() {
    if (_storyIndex < _stories.length - 1) {
      setState(() {
        _storyIndex++;
        _mediaIndex = 0;
      });
      _notifySeen();
      unawaited(_loadCurrent());
      return;
    }
    widget.onCompleted?.call();
    if (widget.closeOnComplete) _close();
  }

  void _goPreviousStory() {
    if (_storyIndex > 0) {
      setState(() {
        _storyIndex--;
        _mediaIndex = 0;
      });
      unawaited(_loadCurrent());
    }
  }

  void _close() {
    widget.onClose?.call();
    if (mounted) Navigator.of(context).maybePop();
  }

  void _onTapUp(TapUpDetails details) {
    if (_paused) return;
    final width = MediaQuery.sizeOf(context).width;
    final x = details.globalPosition.dx;
    if (x > width * 2 / 3) {
      _goNextMedia();
    } else if (x < width / 3) {
      _goPreviousMedia();
    }
  }

  Future<void> _handleAction() async {
    final action = _story.actionFor(_mediaIndex);
    if (action == null || widget.onAction == null) return;
    _pause();
    try {
      await widget.onAction!(_story, _media, action);
    } finally {
      if (mounted) _resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    if (_stories.isEmpty) {
      return Scaffold(backgroundColor: style.backgroundColor);
    }
    return Scaffold(
      backgroundColor: style.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTapUp: _onTapUp,
          onLongPressStart: (_) => _pause(),
          onLongPressEnd: (_) => _resume(),
          onHorizontalDragUpdate: (details) {
            setState(() => _dragOffset += details.delta.dx);
          },
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity.abs() > 200 || _dragOffset.abs() > 80) {
              if (velocity > 0 || _dragOffset > 0) {
                _goPreviousStory();
              } else {
                _goNextStory();
              }
            }
            setState(() => _dragOffset = 0);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.translate(
                offset: Offset(_dragOffset * 0.3, 0),
                child: _buildContent(),
              ),
              _ProgressRow(
                count: _mediaItems.isEmpty ? 1 : _mediaItems.length,
                currentIndex: _mediaIndex,
                progress: _progress,
                style: style,
              ),
              _Header(
                story: _story,
                style: style,
                onClose: _close,
              ),
              if (_story.actionFor(_mediaIndex)?.isVisible == true)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 32,
                  child: Center(
                    child: _ActionChip(
                      action: _story.actionFor(_mediaIndex)!,
                      style: style,
                      onTap: _handleAction,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_error.isNotEmpty) {
      return _ErrorPane(
        message: _error,
        retryLabel: widget.style.retryLabel,
        onRetry: () => unawaited(_loadCurrent()),
      );
    }
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    switch (_media.kind) {
      case StoryMediaKind.image:
        return ColoredBox(
          color: widget.style.backgroundColor,
          child: CachedNetworkImage(
            imageUrl: _media.cleanedUrl,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
        );
      case StoryMediaKind.video:
        final controller = _video;
        if (controller == null || !controller.value.isInitialized) {
          return const SizedBox.shrink();
        }
        return ColoredBox(
          color: widget.style.backgroundColor,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          ),
        );
      case StoryMediaKind.youtube:
      case StoryMediaKind.facebook:
        if (_web == null) return const SizedBox.shrink();
        return ColoredBox(
          color: widget.style.backgroundColor,
          child: WebViewWidget(controller: _web!),
        );
    }
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.count,
    required this.currentIndex,
    required this.progress,
    required this.style,
  });

  final int count;
  final int currentIndex;
  final AnimationController progress;
  final StoryStyle style;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 8,
      left: 8,
      right: 8,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          return Row(
            children: List.generate(count, (index) {
              double value = 0;
              if (index < currentIndex) value = 1;
              if (index == currentIndex) value = progress.value;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 3,
                      backgroundColor: style.progressBackgroundColor,
                      color: style.progressColor,
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.story,
    required this.style,
    required this.onClose,
  });

  final Story story;
  final StoryStyle style;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final thumb = story.resolvedThumbnail;
    return Positioned(
      top: 18,
      left: 12,
      right: 4,
      child: Row(
        children: [
          if (thumb != null && thumb.isNotEmpty)
            CircleAvatar(
              radius: 18,
              backgroundImage: CachedNetworkImageProvider(thumb),
            )
          else
            const CircleAvatar(radius: 18, child: Icon(Icons.person, size: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(story.title, style: style.titleStyle),
                if (story.subtitle != null && story.subtitle!.isNotEmpty)
                  Text(story.subtitle!, style: style.subtitleStyle),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.action,
    required this.style,
    required this.onTap,
  });

  final StoryAction action;
  final StoryStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: style.actionButtonColor,
      borderRadius: BorderRadius.circular(24),
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(action.icon, color: style.actionForegroundColor),
              const SizedBox(width: 8),
              Text(
                style.actionLabel(action.type, customLabel: action.label),
                style: TextStyle(
                  color: style.actionForegroundColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}
