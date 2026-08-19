import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/story.dart';
import '../style/story_style.dart';

/// Instagram-like avatar ring used in a horizontal story tray.
class StoryCircle extends StatelessWidget {
  /// Creates a story avatar.
  const StoryCircle({
    super.key,
    required this.story,
    this.onTap,
    this.style = const StoryStyle(),
    this.size = 72,
    this.showLabel = true,
  });

  /// Story whose thumbnail and seen state are displayed.
  final Story story;

  /// Called when the circle is tapped.
  final VoidCallback? onTap;

  /// Visual tokens.
  final StoryStyle style;

  /// Outer diameter of the ring, in logical pixels.
  final double size;

  /// Whether to show [Story.title] under the avatar.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = style.trayLabelStyle ??
        theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600);

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: size + 8,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient:
                    story.seen ? style.seenGradient : style.unseenGradient,
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: story.resolvedThumbnail == null ||
                          story.resolvedThumbnail!.isEmpty
                      ? Icon(Icons.person, size: size * 0.4)
                      : CachedNetworkImage(
                          imageUrl: story.resolvedThumbnail!,
                          fit: BoxFit.cover,
                          width: size,
                          height: size,
                          errorWidget: (_, __, ___) =>
                              Icon(Icons.person, size: size * 0.4),
                        ),
                ),
              ),
            ),
            if (showLabel) ...[
              const SizedBox(height: 6),
              Text(
                story.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: labelStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
