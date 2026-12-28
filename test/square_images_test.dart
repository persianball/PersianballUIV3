// عکسِ دوره‌ها ۱:۱ است؛ قابش در هر عرضی مربع می‌ماند و متنِ کارت جا می‌شود.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/views/screens/courses_page.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    final manifest = jsonDecode(
        await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
    final family = manifest.firstWhere((f) => f['family'] == 'Estedad');
    final loader = FontLoader('Estedad');
    for (final f in family['fonts']) {
      loader.addFont(rootBundle.load(f['asset'] as String));
    }
    await loader.load();
  });

  for (final double width in [390, 800, 1024, 1280]) {
    testWidgets('کارتِ دوره در عرضِ $width', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = Size(width, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final course = {
        'id': 1,
        'image': '',
        'course_price': 12500000,
        'discount_percentage': 25,
        'category': {'id': 1, 'name_farsi': 'دوره‌های حضوری'},
        'name_farsi': 'دوره‌ی جامعِ آموزشِ فوتبال و تکنیک‌های پیشرفته‌ی دریبل',
        'difficulty': 'نیمه‌پیشرفته',
      };
      await http.runWithClient(() async {
        await t.pumpWidget(const MaterialApp(home: CoursesPage()));
        for (int i = 0; i < 4; i++) {
          await t.pump(const Duration(seconds: 1));
        }
      },
          () => MockClient((r) async => http.Response.bytes(
              utf8.encode(jsonEncode({
                'count': 1,
                'next': null,
                'previous': null,
                'results': r.url.path.endsWith('/product/course/')
                    ? [course]
                    : <Object>[],
              })),
              200)));

      final card = find.byWidgetPredicate(
          (w) => w is Hero && w.tag == 'course_1');
      expect(card, findsOneWidget);
      final frame = t.getSize(
          find.descendant(of: card, matching: find.byType(FullPicture)));
      expect(frame.width, closeTo(frame.height, 0.01));
      expect(t.takeException(), isNull);
    });
  }
}
