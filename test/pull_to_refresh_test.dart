// کشیدن به پایین در هر صفحه درخواستِ تازه می‌فرستد؛ هم بعد از خطا، هم روی
// داده‌ی کش‌شده. اگر خودِ تازه‌سازی شکست بخورد داده‌ی قبلی می‌ماند.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/address/address_bloc.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/bloc/product/product_bloc.dart';
import 'package:persian_ball/bloc/product_detail/product_detail_bloc.dart';
import 'package:persian_ball/bloc/product_detail/product_detail_event.dart';
import 'package:persian_ball/bloc/product_detail/product_detail_state.dart';
import 'package:persian_ball/services/product_service.dart';
import 'package:persian_ball/views/screens/addresses_page.dart';
import 'package:persian_ball/views/screens/cart_page.dart';
import 'package:persian_ball/views/screens/catalog_page.dart';
import 'package:persian_ball/views/screens/courses_page.dart';
import 'package:persian_ball/views/screens/home_page.dart';
import 'package:persian_ball/views/screens/my_course_loader_page.dart';
import 'package:persian_ball/views/screens/notification_page.dart';
import 'package:persian_ball/views/screens/order_detail_page.dart';
import 'package:persian_ball/views/screens/orders_page.dart';
import 'package:persian_ball/views/screens/message_page.dart';
import 'package:persian_ball/views/screens/course_detail_page.dart';
import 'package:persian_ball/views/screens/product_detail.dart';
import 'package:persian_ball/views/screens/super_course_page.dart';
import 'package:persian_ball/views/widgets/pull_to_refresh.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool _down = false;
String _name = 'کفش یک';
final List<String> _asked = [];

Map<String, dynamic> get _product => {
      'id': 9,
      'name_farsi': _name,
      'price': 1000,
      'category': {'id': 1, 'name_farsi': 'کفش'},
      'published': true,
      'created_at': '2026-01-01',
    };

/// قیمتِ سایزِ ۴۰؛ سایزِ ۳۹ پیش‌فرض است
int _price40 = 2000;

Map<String, dynamic> get _detail => {
      'id': 9,
      'name_farsi': _name,
      'images': [],
      'price': 1000,
      'variants': [
        {
          'id': 90,
          'color': 'سفید',
          'color_rgb': 'ffffff',
          'product_name': _name,
          'is_active': true,
          'images': [],
          'size_variants': [
            for (final (id, size, price) in [(1, '39', 1000), (2, '40', _price40)])
              {
                'id': id,
                'size': size,
                'price': price,
                'count': 5,
                'discount_percentage': 0,
                'is_active': true,
              },
          ],
        }
      ],
      'category': {'id': 1, 'name_farsi': 'کفش', 'image': null},
      'simillar_products': [],
      'avg_rate': 0,
      'comments': [],
      'faqs': [],
    };

http.Response _json(Object o) =>
    http.Response.bytes(utf8.encode(jsonEncode(o)), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});

final _client = MockClient((r) async {
  _asked.add(r.url.path);
  if (_down) return http.Response('خراب', 500,
      headers: {'content-type': 'text/plain; charset=utf-8'});
  if (r.url.path.endsWith('/product/9/')) return _json(_detail);
  return _json({
    'count': 1,
    'next': null,
    'previous': null,
    'results': [
      if (r.url.path.endsWith('/product/product/')) _product,
    ],
  });
});

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _run(WidgetTester t, Widget page, Future<void> Function() body,
    {bool loggedIn = true, double width = 420}) async {
  SharedPreferences.setMockInitialValues(
      loggedIn ? {'auth_token': 'x', 'token': 'x'} : {});
  t.view.physicalSize = Size(width, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  _asked.clear();
  await http.runWithClient(() async {
    await t.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CartBloc()),
        BlocProvider(create: (_) => ProductBloc()),
        BlocProvider(create: (_) => AddressBloc()),
      ],
      child: MaterialApp(home: page),
    ));
    await _settle(t);
    await body();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }, () => _client);
}

Future<void> _pull(WidgetTester t) async {
  _asked.clear();
  await t.flingFrom(const Offset(210, 450), const Offset(0, 380), 1200);
  await _settle(t);
}

void main() {
  setUp(() {
    _down = false;
    _name = 'کفش یک';
    ProductService.clearCache();
  });

  for (final (name, page) in <(String, Widget Function())>[
    ('خانه', () => HomePage()),
    ('فروشگاه', () => const Scaffold(body: CatalogPage())),
  ]) {
    testWidgets('$name: بعدِ خطا با کشیدن می‌آید و با قطعی پاک نمی‌شود',
        (t) async {
      _down = true;
      await _run(t, page(), () async {
        expect(find.text('تلاش مجدد'), findsOneWidget);
        _down = false;
        await _pull(t);
        expect(find.textContaining('کفش یک'), findsWidgets);

        _name = 'کفش دو';
        await _pull(t);
        expect(find.textContaining('کفش دو'), findsWidgets);
        expect(find.textContaining('کفش یک'), findsNothing);

        _down = true;
        await _pull(t);
        expect(find.textContaining('کفش دو'), findsWidgets);
        expect(find.textContaining('تازه‌سازی انجام نشد'), findsOneWidget);
      });
    });
  }

  for (final (name, page, path) in <(String, Widget Function(), String)>[
    ('دوره‌ها', () => const CoursesPage(), '/product/course/'),
    ('جزییات دوره', () => const CourseDetailPage(id: 77), '/course/77/'),
    ('مسیر', () => const SuperCoursePage(idOrSlug: '7'), '/super-course/7/'),
    ('آدرس‌ها', () => const AddressesPage(), 'address'),
    ('سبد', () => CartPage(), 'basket'),
    ('سفارش‌ها', () => const OrdersPage(), 'order'),
    ('جزییات سفارش', () => const OrderDetailPage(orderId: 3), 'order'),
    ('پیام‌ها', () => MessagePage(), 'message'),
    ('اعلان‌ها', () => NotificationPage(), 'message'),
    ('دوره‌ی من', () => const MyCourseLoaderPage(courseId: 5), 'user-course'),
  ]) {
    testWidgets('$name: صفحه‌ی خطا با کشیدن دوباره درخواست می‌دهد', (t) async {
      _down = true;
      await _run(t, page(), () async {
        expect(find.byType(PullToRefresh), findsOneWidget);
        await _pull(t);
        expect(_asked.where((p) => p.contains(path)), isNotEmpty,
            reason: '$_asked');
      });
    });
  }

  testWidgets('محصول: سایزِ انتخابی می‌ماند و قیمتش تازه می‌شود', (t) async {
    await _run(t, const ProductDetailPage(productId: 9), () async {
      final bloc = t
          .element(find.byType(ProductDetailView))
          .read<ProductDetailVariantBloc>();
      final variant = (bloc.state as ProductDetailSizeChanged).productVariant;
      bloc.add(ChangeProductSizeEvent(variant, variant.sizeVariants.last));
      await _settle(t);

      _price40 = 2500;
      await _pull(t);
      expect(_asked.where((p) => p.endsWith('/product/9/')), isNotEmpty);
      final now = bloc.state as ProductDetailSizeChanged;
      expect(now.productSize.id, 2);
      expect(now.productSize.price, 2500);

      _down = true;
      await _pull(t);
      expect(find.textContaining('کفش یک'), findsWidgets);
      expect(find.textContaining('تازه‌سازی انجام نشد'), findsOneWidget);
    }, width: 800);
  });
}
