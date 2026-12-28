import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/views/screens/product_detail.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _detail(int id, String name, String category,
        {int? price, List<(int, String, int)> sizes = const []}) =>
    {
      'id': id,
      'name_farsi': name,
      'name_english': null,
      'description': null,
      'image': null,
      'images': [],
      'price': price,
      'discount_percentage': null,
      'variants': [
        {
          'id': id * 10,
          'image': null,
          'color': 'سفید',
          'color_rgb': 'ffffff',
          'product_name': name,
          'is_active': true,
          'icon': null,
          'video': null,
          'images': [],
          'size_variants': [
            for (final (sid, size, p) in sizes)
              {
                'id': sid,
                'size': size,
                'price': p,
                'count': 5,
                'discount_percentage': 0,
                'is_active': true,
              },
          ],
        }
      ],
      'category': {'id': 1, 'name_farsi': category, 'image': null},
      'simillar_products': [],
      'avg_rate': 0,
      'comments': [],
      'faqs': [],
    };

void main() {
  testWidgets('محصولِ بی‌سایز، سایز و قیمتِ محصولِ قبلی را نشان نمی‌دهد',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    // پهن‌تر از گوشی، چون فونتِ پیش‌فرضِ تست هر حرف را مربعِ کامل می‌کشد
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final nav = GlobalKey<NavigatorState>();
    final client = MockClient((req) async {
      final shoe = req.url.path.contains('/8001/');
      return http.Response.bytes(
          utf8.encode(jsonEncode(shoe
              ? _detail(8001, 'کفش فلو', 'کفش',
                  price: 3360000, sizes: [(501, '39', 3360000)])
              : _detail(8002, 'تی شرت', 'توپ'))),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });

    await http.runWithClient(() async {
      await t.pumpWidget(BlocProvider(
        create: (_) => CartBloc(),
        child: MaterialApp(
          navigatorKey: nav,
          home: const ProductDetailPage(productId: 8001),
        ),
      ));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 2));
      expect(find.text('3,360,000 تومان'), findsOneWidget);
      expect(find.text('راهنمای سایز'), findsOneWidget);
      expect(find.text('افزودن به سبد'), findsOneWidget);

      nav.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const ProductDetailPage(productId: 8002)));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('تی شرت'), findsWidgets);
      expect(find.text('3,360,000 تومان'), findsNothing);
      expect(find.text('راهنمای سایز'), findsNothing);
      expect(find.text('استعلام قیمت'), findsOneWidget);
      expect(find.text('فعلاً قابل سفارش نیست'), findsOneWidget);
    }, () => client);
  });

  testWidgets('توضیحاتِ خالی پنهان است ولی نظرات همیشه می‌آید؛ ویدیوی معرفی باکسِ جدا دارد',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> open(int id, Map<String, dynamic> extra) async {
      final client = MockClient((_) async => http.Response.bytes(
          utf8.encode(jsonEncode({..._detail(id, 'x', 'توپ'), ...extra})),
          200));
      await http.runWithClient(() async {
        await t.pumpWidget(BlocProvider(
          key: ValueKey(id),
          create: (_) => CartBloc(),
          child: MaterialApp(home: ProductDetailPage(productId: id)),
        ));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(seconds: 2));
      }, () => client);
    }

    await open(8101, {
      'editor': '<p>&nbsp;</p>',
      'video': null,
      'faqs': null,
      'comments': null,
      'simillar_products': null,
    });
    expect(find.text('توضیحات کامل'), findsNothing);
    expect(find.text('سوالات متداول'), findsNothing);
    expect(find.text('ویدیوی معرفی محصول'), findsNothing);
    expect(find.text('نظرات'), findsOneWidget);

    await open(8102, {
      'editor': '<p>متن</p>',
      'video': 'https://a.arvanvod.ir/x/y/h_,k.mp4.list/master.m3u8',
    });
    expect(find.text('توضیحات کامل'), findsOneWidget);
    expect(find.text('ویدیوی معرفی محصول'), findsOneWidget);
  });
}
