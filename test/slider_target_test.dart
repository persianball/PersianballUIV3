// هر نسخه کدام دسته‌ی اسلایدر را می‌گیرد و ضربه روی اسلاید کجا می‌رود.
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/core/slider_link.dart';
import 'package:persian_ball/models/slider_item.dart';

String? _route(String type, {Object? id, String? url}) =>
    SliderLink.routeOf(SliderItem.fromJson({
      'image': '/a.jpg',
      'slider_type': type,
      'unique_id': id,
      'click_url': url,
    }, 'https://pball.ah8ad3.ir/'));

void main() {
  group('دسته', () {
    tearDown(() => SliderCategory.web = false);

    test('وب: تبلت و دسکتاپ site_، گوشی app_', () {
      SliderCategory.web = true;
      for (final w in [768.0, 1000.0, 1280.0]) {
        expect(SliderCategory.of(SliderPage.home, width: w), 5);
        expect(SliderCategory.of(SliderPage.academy, width: w), 4);
      }
      expect(SliderCategory.of(SliderPage.home, width: 390), 1);
      expect(SliderCategory.of(SliderPage.academy, width: 390), 2);
      expect(SliderCategory.used, containsAll([1, 2, 4, 5]));
    });

    test('اپ: همیشه app_، حتی روی تبلت', () {
      SliderCategory.web = false;
      for (final w in [390.0, 800.0, 1280.0]) {
        expect(SliderCategory.of(SliderPage.home, width: w), 1);
        expect(SliderCategory.of(SliderPage.academy, width: w), 2);
      }
      expect(SliderCategory.used, [1, 2]);
    });
  });

  group('مقصد', () {
    test('unique_id، عدد یا رشته، بر لینک مقدم است', () {
      expect(_route('course', id: 21), '/course/21');
      expect(_route('class', id: 21), '/course/21');
      expect(_route('product', id: '9'), '/product/9');
      expect(_route('product', id: 9, url: 'https://persianball.ir/product/2'),
          '/product/9');
    });

    test('بدونِ unique_id شناسه از لینک می‌آید', () {
      expect(
          _route('course',
              url: 'https://persianball.github.io/PersianballUIV3/#/course/4'),
          '/course/4');
      expect(_route('course', url: 'https://web2.persianball.ir/shop/course?id=4'),
          '/course/4');
      expect(_route('product', url: 'https://persianball.ir/product/9/'),
          '/product/9');
    });

    test('بی‌مقصد و لینکِ بیرونی', () {
      expect(_route('product'), isNull);
      expect(_route('picture', id: 4), isNull);
      expect(_route('url', url: 'https://example.com/course/4'), isNull);
      expect(_route('url', url: 'https://persianball.ir/courses'), '/courses');
    });
  });
}
