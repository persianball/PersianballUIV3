// اسکرولِ روان روی گوشی: کارتِ برگشته دوباره محو وارد نمی‌شود، پس‌زمینه‌ی
// محو زنده حساب نمی‌شود و ویدیوی دیده‌نشده پخش نمی‌شود.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';
import 'package:persian_ball/views/widgets/motion.dart';
import 'package:persian_ball/views/widgets/slider_video.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _FakeVideo extends VideoPlayerPlatform {
  bool playing = false;

  @override
  Future<void> init() async {}
  @override
  Future<int?> create(DataSource dataSource) async => 1;
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async => 1;
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    final c = StreamController<VideoEvent>();
    c.onListen = () => c.add(VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(minutes: 1),
        size: const Size(1280, 720),
        rotationCorrection: 0));
    c.onCancel = () async {};
    return c.stream;
  }

  @override
  Future<void> play(int playerId) async => playing = true;
  @override
  Future<void> pause(int playerId) async => playing = false;
  @override
  Future<void> dispose(int playerId) async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(color: Colors.green);
  @override
  Future<void> setWebOptions(int playerId, VideoPlayerWebOptions o) async {}
}

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('کارتی که با اسکرول برمی‌گردد دوباره محو وارد نمی‌شود',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: ListView.builder(
            itemCount: 40,
            itemBuilder: (_, i) => FadeSlideIn(
                child: SizedBox(height: 300, child: Text('c$i'))))));
    await t.pumpAndSettle();
    final position =
        t.state<ScrollableState>(find.byType(Scrollable)).position;
    position.jumpTo(5000);
    await t.pump();
    position.jumpTo(100);
    await t.pump();
    final fade = t.widget<FadeTransition>(find
        .ancestor(of: find.text('c0'), matching: find.byType(FadeTransition))
        .first);
    expect(fade.opacity.value, 1);
  });

  testWidgets('پس‌زمینه‌ی محو، فیلترِ زنده ندارد', (t) async {
    await t.pumpWidget(const MaterialApp(
        home: FullPicture(url: 'https://x.test/media/a.png')));
    expect(find.byType(ImageFiltered), findsNothing);
  });

  testWidgets('ویدیوی بیرون از دید یا تبِ پنهان پخش نمی‌شود', (t) async {
    final video = _FakeVideo();
    VideoPlayerPlatform.instance = video;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);

    Widget page({bool active = true}) => MaterialApp(
          home: TickerMode(
            enabled: active,
            child: Scaffold(
              body: SingleChildScrollView(
                controller: scroll,
                child: const Column(children: [
                  SizedBox(
                      height: 200,
                      child: SliderVideo(videoUrl: 'https://v.test/a.mp4')),
                  SizedBox(height: 3000),
                ]),
              ),
            ),
          ),
        );

    await t.pumpWidget(page());
    await _settle(t);
    expect(video.playing, isTrue);

    scroll.jumpTo(1000);
    await _settle(t);
    expect(video.playing, isFalse, reason: 'بیرون از دید');

    scroll.jumpTo(0);
    await _settle(t);
    expect(video.playing, isTrue);

    await t.pumpWidget(page(active: false));
    await _settle(t);
    expect(video.playing, isFalse, reason: 'تبِ پنهان');

    await t.pumpWidget(page());
    await _settle(t);
    expect(video.playing, isTrue);

    await t.pumpWidget(const SizedBox());
  });
}
