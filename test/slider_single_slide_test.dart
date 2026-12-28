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
          desktop: size.width > 1000, forceRefresh: true),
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

  testWidgets('موبایل: چند اسلاید همچنان حلقه می‌زنند', (t) async {
    await _pump(t, const Size(400, 800), 3);
    // دو طرفِ اسلایدِ اول، دومی و آخری دیده می‌شوند
    for (int i = 0; i < 3; i++) {
      expect(find.text('slide $i'), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
  });

  for (final (name, size, width) in [
    ('موبایل', const Size(400, 800), 350.0),
    ('دسکتاپ', const Size(1200, 900), 1200.0),
  ]) {
    testWidgets('$name: کادر هم‌نسبتِ عکس است و عکس بریده نمی‌شود', (t) async {
      await _pump(t, size, 1, desktopHeight: null);
      final box = t.getSize(find.byType(CarouselSlider));
      expect(box.height, closeTo(width / AppSlider.defaultRatio, 0.5));
      expect(
          t.widget<AppNetworkImage>(find.byType(AppNetworkImage)).fit,
          BoxFit.contain);
      await t.pumpWidget(const SizedBox());
    });
  }
}
