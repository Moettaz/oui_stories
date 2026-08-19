import 'package:flutter/material.dart';

import '../models/story.dart';
import '../style/story_style.dart';
import 'story_circle.dart';
import 'story_viewer.dart';

/// Horizontal list of [StoryCircle] avatars, similar to Instagram's tray.
class StoryTray extends StatelessWidget {
  /// Creates a tray.
  ///
  /// When [openViewer] is true (the default), tapping a circle pushes a
  /// [StoryViewer]. Use [onStoryTap] to mark the story as seen on your backend.
  const StoryTray({
    super.key,
    required this.stories,
    this.onStoryTap,
    this.style = const StoryStyle(),
    this.height = 110,
    this.circleSize = 72,
    this.openViewer = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  /// Stories to render, in display order.
  final List<Story> stories;

  /// Called with the tapped index before the viewer opens.
  final void Function(int index)? onStoryTap;

  /// Visual tokens shared with the viewer.
  final StoryStyle style;

  /// Tray height.
  final double height;

  /// Avatar diameter.
  final double circleSize;

  /// When true, tapping a circle opens [StoryViewer] via [Navigator.push].
  final bool openViewer;

  /// Outer padding around the list.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (stories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        physics: const BouncingScrollPhysics(),
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final story = stories[index];
          return StoryCircle(
            story: story,
            style: style,
            size: circleSize,
            onTap: () {
              onStoryTap?.call(index);
              if (!openViewer) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StoryViewer(
                    stories: stories,
                    initialIndex: index,
                    style: style,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
