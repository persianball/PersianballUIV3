// هر نسخه کدام دسته‌ی اسلایدر را می‌گیرد و ضربه روی اسلاید کجا می‌رود.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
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
    tearDown(() {
      SliderCategory.web = false;
      debugDefaultTargetPlatformOverride = null;
    });

    void expectSlides(Size size, {required bool site}) {
      expect(SliderCategory.of(SliderPage.home, size: size), site ? 5 : 1,
          reason: '$size');
      expect(SliderCategory.of(SliderPage.academy, size: size), site ? 4 : 2,
          reason: '$size');
    }

    test('وبِ دسکتاپ: پنجره‌ی پهن site_، پنجره‌ی باریک app_', () {
      SliderCategory.web = true;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expectSlides(const Size(768, 1024), site: true);
      expectSlides(const Size(1280, 450), site: true);
      expectSlides(const Size(500, 900), site: false);
      expect(SliderCategory.used, containsAll([1, 2, 4, 5]));
    });

    test('وب روی گوشیِ اندروید و iOS: app_، ایستاده یا خوابیده', () {
      SliderCategory.web = true;
      for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
        debugDefaultTargetPlatformOverride = p;
        expectSlides(const Size(390, 844), site: false);
        expectSlides(const Size(844, 390), site: false);
        expectSlides(const Size(932, 430), site: false);
      }
    });

    test('وب روی تبلتِ اندروید و iPad: site_', () {
      SliderCategory.web = true;
      for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
        debugDefaultTargetPlatformOverride = p;
        expectSlides(const Size(600, 960), site: true);
        expectSlides(const Size(960, 540), site: true);
        expectSlides(const Size(1024, 1366), site: true);
      }
    });

    test('اپ: همیشه app_، حتی روی تبلت', () {
      SliderCategory.web = false;
      for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
        debugDefaultTargetPlatformOverride = p;
        expectSlides(const Size(390, 844), site: false);
        expectSlides(const Size(1280, 800), site: false);
      }
      expect(SliderCategory.used, [1, 2]);
    });
  });

  group('مقصد', () {
    test('اسلایدِ url به لینکش می‌رود، نه unique_id', () {
      expect(_route('url', id: 9, url: 'https://persianball.ir/course/4'),
          '/course/4');
      // بیرونِ اپ: صفحه‌ی داخلی ندارد و در مرورگرِ درون‌برنامه باز می‌شود
      expect(_route('url', id: 9, url: 'https://example.com/a'), isNull);
    });

    test('لینکِ نسخه‌ی وبِ خودِ اپ داخلِ اپ باز می‌شود', () {
      const base = 'https://persianball.github.io/PersianballUIV3/#';
      expect(_route('url', url: '$base/course/4'), '/course/4');
      expect(_route('url', url: '$base/product/9'), '/product/9');
      expect(_route('url', url: 'https://persianball.github.io/other'), isNull);
    });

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
