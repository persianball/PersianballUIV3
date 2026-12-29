// متن و دکمه روی هر دو نوع اسلاید، مقصدِ ضربه، و عکس به‌عنوانِ پیش‌نمایشِ ویدیو.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/models/slider_item.dart';
import 'package:persian_ball/services/slider_service.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';
import 'package:persian_ball/views/widgets/app_slider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<List<String>> _show(WidgetTester t, Size size,
    {required bool video, required bool button}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final client = MockClient((r) async => http.Response.bytes(
      utf8.encode(jsonEncode({
        'next': null,
        'results': [
          {
            'image': '/media/images/poster.jpg',
            if (video) 'video': 'https://v.test/a.m3u8',
            'slider_type': video ? 'video' : 'picture',
            'header_text': 'سرتیتر',
            if (button) 'button_text': 'خرید',
            'click_url': 'https://persianball.ir/course/4',
          },
        ],
      })),
      200));
  await t.runAsync(() => http.runWithClient(
      () => SliderService.forPage(SliderPage.home,
          size: size, forceRefresh: true),
      () => client));
  final pushed = <String>[];
  await t.pumpWidget(MaterialApp(
    onGenerateRoute: (s) {
      if (s.name == '/') {
        return MaterialPageRoute(
            builder: (_) => const Scaffold(
                body: SingleChildScrollView(
                    child: AppSlider(page: SliderPage.home))));
      }
      pushed.add(s.name!);
      return MaterialPageRoute(builder: (_) => const Scaffold());
    },
  ));
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  return pushed;
}

Future<void> _tapCorner(WidgetTester t) async {
  final box = t.getRect(find.byType(AppSlider));
  await t.tapAt(box.topLeft + const Offset(40, 40));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    for (final video in [false, true]) {
      final name = '${size.width.toInt()} ${video ? 'ویدیو' : 'عکس'}';

      testWidgets('$name: با دکمه، فقط دکمه باز می‌کند', (t) async {
        final pushed = await _show(t, size, video: video, button: true);
        expect(find.text('سرتیتر'), findsOneWidget);
        await _tapCorner(t);
        expect(pushed, isEmpty);
        await t.tap(find.text('خرید'));
        await t.pump(const Duration(milliseconds: 500));
        expect(pushed, ['/course/4']);
      });

      testWidgets('$name: بی‌دکمه، همه‌جای اسلاید باز می‌کند', (t) async {
        final pushed = await _show(t, size, video: video, button: false);
        expect(find.text('سرتیتر'), findsOneWidget);
        await _tapCorner(t);
        expect(pushed, ['/course/4']);
      });
    }

    testWidgets('${size.width.toInt()}: عکسِ اسلاید پیش‌نمایشِ ویدیوست',
        (t) async {
      await _show(t, size, video: true, button: false);
      expect(
          t.widgetList<AppNetworkImage>(find.byType(AppNetworkImage)).any(
              (i) => i.url?.endsWith('poster.jpg') ?? false),
          isTrue);
    });
  }
}
