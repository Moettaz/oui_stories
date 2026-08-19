# Changelog

## 0.1.3

- Add pub.dev screenshots for the story tray, viewer, and action button.

## 0.1.2

- Declare Android, iOS, and macOS in `pubspec.yaml` so pub.dev no longer shows unknown platforms.

## 0.1.1

- Credit Moatez Zaghdoudi as the package author in the license, README, and example.

## 0.1.0

- Published as `flutter_story_kit` (`flutter_story` is already taken on pub.dev).

- Initial release.
- Story viewer for images, native videos, YouTube, and Facebook embeds.
- `YoutubeLink` helpers (video id, embed URL, thumbnail, watch URL).
- Horizontal `StoryTray` / `StoryCircle` with seen and unseen rings.
- `StoryPreloader` for images and native videos.
- Generic `Story`, `StoryMedia`, and `StoryAction` models with JSON `fromMap`.
- Callbacks for seen, action, close, and completed — no app navigation inside the package.
