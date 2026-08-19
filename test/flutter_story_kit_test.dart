import 'package:flutter_story_kit/flutter_story_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('YoutubeLink', () {
    test('detects youtube hosts', () {
      expect(
        YoutubeLink.isYoutube('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        isTrue,
      );
      expect(YoutubeLink.isYoutube('https://youtu.be/dQw4w9WgXcQ'), isTrue);
      expect(
        YoutubeLink.isYoutube('https://m.youtube.com/watch?v=dQw4w9WgXcQ'),
        isTrue,
      );
      expect(YoutubeLink.isYoutube('https://example.com/video.mp4'), isFalse);
    });

    test('extracts video ids from common URL shapes', () {
      const id = 'dQw4w9WgXcQ';
      expect(YoutubeLink.videoId('https://www.youtube.com/watch?v=$id'), id);
      expect(YoutubeLink.videoId('https://youtu.be/$id'), id);
      expect(YoutubeLink.videoId('https://www.youtube.com/embed/$id'), id);
      expect(YoutubeLink.videoId('https://www.youtube.com/shorts/$id'), id);
      expect(YoutubeLink.videoId('https://www.youtube.com/live/$id'), id);
      expect(YoutubeLink.videoId(id), id);
    });

    test('builds a muted autoplay embed URL', () {
      final embed = YoutubeLink.embedUrl('https://youtu.be/dQw4w9WgXcQ');
      expect(embed, contains('youtube.com/embed/dQw4w9WgXcQ'));
      expect(embed, contains('autoplay=1'));
      expect(embed, contains('mute=1'));
      expect(embed, contains('playsinline=1'));
    });

    test('throws on invalid URLs', () {
      expect(
        () => YoutubeLink.embedUrl('https://example.com'),
        throwsArgumentError,
      );
    });
  });

  group('FacebookLink', () {
    test('detects facebook hosts', () {
      expect(
        FacebookLink.isFacebook('https://www.facebook.com/watch/?v=123'),
        isTrue,
      );
      expect(FacebookLink.isFacebook('https://youtu.be/abc'), isFalse);
    });

    test('extracts a numeric video id', () {
      expect(
        FacebookLink.videoId('https://www.facebook.com/page/videos/123456'),
        '123456',
      );
      expect(
        FacebookLink.videoId('https://www.facebook.com/reel/987'),
        '987',
      );
    });
  });

  group('Story models', () {
    test('fromMap reads items and youtube type', () {
      final story = Story.fromMap({
        'id': 12,
        'title': 'Promo',
        'seen': false,
        'items': [
          {
            'media_type': 'youtube',
            'media_url': 'https://youtu.be/dQw4w9WgXcQ',
            'duration': 15,
            'action_type': 'weblink',
            'related_id': 'https://example.com',
          },
        ],
      });

      expect(story.id, '12');
      expect(story.media, hasLength(1));
      expect(story.media.first.kind, StoryMediaKind.youtube);
      expect(story.media.first.duration, const Duration(seconds: 15));
      expect(story.actionFor(0)?.normalizedType, 'weblink');
      expect(story.actionFor(0)?.url, 'https://example.com');
    });

    test('fromMap falls back to video_url', () {
      final story = Story.fromMap({
        'id': 'legacy',
        'title': 'Old',
        'video_url': 'https://cdn.example.com/story.mp4',
        'duration': 8000,
      });

      expect(story.media.first.kind, StoryMediaKind.video);
      expect(story.videoUrl, contains('story.mp4'));
    });

    test('detects image URLs', () {
      final media = StoryMedia.fromMap({
        'url': 'https://cdn.example.com/photo.jpg',
        'duration': 5,
      });
      expect(media.kind, StoryMediaKind.image);
    });
  });
}
