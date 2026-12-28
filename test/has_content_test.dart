import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/utils/has_content.dart';
import 'package:persian_ball/utils/video_thumbnail.dart';

void main() {
  test('فیلدِ خالی، null و HTMLِ بی‌محتوا نمایش داده نمی‌شود', () {
    for (final raw in [null, '', '  \n', 'null', '<p>&nbsp;</p>', '<p>null</p>',
      '<h1>\u00A0</h1><p>\u200C</p>']) {
      expect(hasContent(raw), isFalse, reason: '$raw');
    }
  });

  test('متن یا HTMLِ فقط‌تصویر محتواست', () {
    expect(hasContent('توضیح'), isTrue);
    expect(hasContent('<p>&nbsp;توضیح</p>'), isTrue);
    expect(hasContent('<figure><img src="/a.jpg"></figure>'), isTrue);
    expect(hasContent('https://x.arvanvod.ir/a/b/h_,k.mp4.list/master.m3u8'),
        isTrue);
  });

  test('کاورِ ویدیوی آروان کنارِ خودِ ویدیوست', () {
    expect(
        videoThumbnailCandidates(
            'https://ahmadrezafs.arvanvod.ir/2GAK/NvrdP/h_,144_200,k.mp4.list/master.m3u8'),
        [
          'https://ahmadrezafs.arvanvod.ir/2GAK/NvrdP/thumbnail.jpg',
          'https://ahmadrezafs.arvanvod.ir/2GAK/NvrdP/thumbnail.png',
        ]);
    expect(videoThumbnailCandidates('https://example.com/a/b/c.mp4'), isEmpty);
    expect(videoThumbnailCandidates(null), isEmpty);
  });
}
