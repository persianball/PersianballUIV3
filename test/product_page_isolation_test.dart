import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/models/ProductModel.dart';
import 'package:persian_ball/services/product_service.dart';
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

Product _listed(int id, int? price) => Product(
      id: id,
      price: price,
      category: Category(id: 1, nameFarsi: 'کفش'),
      nameFarsi: 'محصول $id',
      published: true,
      createdAt: '2026-01-01',
      images: const [],
      similarProducts: const [],
    );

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

  group('قیمتِ جاافتاده‌ی لیست', () {
    test('فقط بی‌قیمت‌ها از جزییات پر می‌شوند و خطای یکی بقیه را خراب نمی‌کند',
        () async {
      final asked = <int>[];
      final out = await ProductService.fillMissingPrices(
        [_listed(1, 100), _listed(2, null), _listed(3, null)],
        loadDetail: (id) async {
          asked.add(id);
          if (id == 3) throw Exception('قطع');
          return ProductDetail.fromJson(_detail(id, 'x', 'کفش', price: 3550000));
        },
      );
      expect(asked, [2, 3]);
      expect(out.map((p) => p.price), [100, 3550000, null]);
      expect(out.map((p) => p.id), [1, 2, 3]);
    });

    test('وقتی چیزی پر نشد همان لیست برمی‌گردد', () async {
      final list = [_listed(1, 100)];
      expect(
          identical(
              await ProductService.fillMissingPrices(list,
                  loadDetail: (_) => fail('نباید درخواستی برود')),
              list),
          isTrue);
    });
  });
}
