import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/models/slider_item.dart';
import 'package:persian_ball/services/slider_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _row(String image) =>
    {'image': image, 'slider_type': 'picture', 'sorting_order': 0};

/// [byCategory] عکس‌های هر دسته؛ عکسی که اسمش «gone» دارد روی سرور نیست.
Future<List<String>> _load(
    int category, Map<int, List<String>> byCategory) async {
  SharedPreferences.setMockInitialValues({});
  final client = MockClient((req) async {
    if (req.method == 'HEAD') {
      if (req.url.path.contains('offline')) throw http.ClientException('قطع');
      return http.Response('', req.url.path.contains('gone') ? 404 : 200);
    }
    final c = int.parse(req.url.queryParameters['category']!);
    return http.Response(
        jsonEncode({
          'next': null,
          'results': [for (final i in byCategory[c] ?? const []) _row(i)],
        }),
        200);
  });
  final items = await http.runWithClient(
      () => SliderService.fetchCategory(category, forceRefresh: true),
      () => client);
  return [for (final i in items) Uri.parse(i.imageUrl).path];
}

void main() {
  const phone = SliderCategory.appHomePage;
  const desktop = SliderCategory.siteMainHomePage;

  test('اسلایدِ بی‌عکس حذف می‌شود، خطای شبکه نه', () async {
    expect(
        await _load(phone, {
          phone: ['/ok.jpg', '/gone.jpg', '/offline.jpg'],
          desktop: ['/desktop.jpg'],
        }),
        ['/ok.jpg', '/offline.jpg']);
  });

  test('همه‌ی عکس‌های موبایل پاک شده → اسلایدهای دسکتاپ', () async {
    expect(
        await _load(phone, {
          phone: ['/gone1.jpg', '/gone2.jpg'],
          desktop: ['/desktop.jpg', '/gone3.jpg'],
        }),
        ['/desktop.jpg']);
  });

  test('دسته‌ای که ادمین خالی گذاشته خالی می‌ماند', () async {
    expect(
        await _load(phone, {
          desktop: ['/desktop.jpg'],
        }),
        isEmpty);
  });

  test('خطای سرور هنگام تازه‌سازی اسلایدهای قبلی را پاک نمی‌کند', () async {
    await _load(phone, {
      phone: ['/ok.jpg'],
    });
    final items = await http.runWithClient(
        () => SliderService.fetchCategory(phone, forceRefresh: true),
        () => MockClient((_) async => http.Response('', 502)));
    expect(items.map((i) => Uri.parse(i.imageUrl).path), ['/ok.jpg']);
  });
}
