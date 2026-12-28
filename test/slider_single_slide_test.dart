import 'dart:convert';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/models/slider_item.dart';
import 'package:persian_ball/services/slider_service.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';
import 'package:persian_ball/views/widgets/app_slider.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester t, Size size, int count,
    {double? desktopHeight = 400}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final client = MockClient((req) async => req.method == 'HEAD'
      ? http.Response('', 200)
      : http.Response(
          jsonEncode({
            'next': null,
            'results': [
              for (int i = 0; i < count; i++)
                {
                  'image': '/s$i.jpg',
                  'slider_type': 'picture',
                  'text': 'slide $i',
                  'sorting_order': i,
                },
            ],
          }),
          200));
  await t.runAsync(() => http.runWithClient(
      () => SliderService.forPage(SliderPage.home,
          width: size.width, forceRefresh: true),
      () => client));
  await t.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: AppSlider(page: SliderPage.home, desktopHeight: desktopHeight),
      ),
    ),
  ));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final (name, size) in [
    ('موبایل', const Size(400, 800)),
    ('دسکتاپ', const Size(1280, 800)),
  ]) {
    testWidgets('$name: تنها اسلاید یک‌بار دیده می‌شود و تکان نمی‌خورد',
        (t) async {
      await _pump(t, size, 1);
      expect(find.text('slide 0'), findsOneWidget);
      final before = t.getCenter(find.text('slide 0'));
      await t.drag(find.byType(CarouselSlider), const Offset(300, 0));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('slide 0'), findsOneWidget);
      expect(t.getCenter(find.text('slide 0')), before);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('موبایل: هر بار یک اسلایدِ تمام‌عرض، و حلقه می‌زند', (t) async {
    await _pump(t, const Size(400, 800), 3);
    // همسایه‌ها از کناره‌ها پیدا نیستند
    expect(find.text('slide 0').hitTestable(), findsOneWidget);
    expect(find.text('slide 1').hitTestable(), findsNothing);
    expect(find.text('slide 2').hitTestable(), findsNothing);
    final card = t.getRect(find.byType(SquircleClip).first);
    expect(card.width, 368);
    expect(card.height, closeTo(368 * 9 / 16, 0.5));

    // کشیدن به عقب از اسلایدِ اول به آخری می‌رسد
    await t.fling(find.byType(CarouselSlider), const Offset(-300, 0), 1000);
    for (int i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('slide 0').hitTestable(), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('عکس بریده نمی‌شود', (t) async {
    for (final size in [const Size(400, 800), const Size(1200, 900)]) {
      await _pump(t, size, 1, desktopHeight: null);
      expect(t.widget<AppNetworkImage>(find.byType(AppNetworkImage)).fit,
          BoxFit.contain);
    }
    // هیروی دسکتاپ هم‌نسبتِ خودِ عکس است
    expect(t.getSize(find.byType(CarouselSlider)).height,
        closeTo(1200 / AppSlider.defaultRatio, 0.5));
    await t.pumpWidget(const SizedBox());
  });
}
