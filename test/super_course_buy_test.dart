// دوره‌ی جامع در همان فهرستِ دوره‌هاست، قیمتِ خودش را دارد و به سبد می‌رود.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/models/CartModel.dart';
import 'package:persian_ball/services/cart_service.dart';
import 'package:persian_ball/views/screens/courses_page.dart';
import 'package:persian_ball/views/screens/super_course_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

int? _price = 5000000;

Map<String, dynamic> get _super => {
      'id': 7,
      'name_farsi': 'دوره قهرمانان',
      'price': _price,
      'discount_percentage': 10,
      'courses': [
        {'id': 21, 'name_farsi': 'دریبل پایه', 'price': 1000},
      ],
    };

http.Response _json(Object o, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(o)), code);

final List<Object?> _posted = [];

final _client = MockClient((r) async {
  final p = r.url.path;
  if (r.method == 'POST' || r.method == 'PUT') {
    _posted.add(jsonDecode(r.body));
    return _json({}, r.method == 'POST' ? 201 : 200);
  }
  if (p.endsWith('/super-course/7/')) return _json(_super);
  return _json({
    'count': 1,
    'next': null,
    'previous': null,
    'results': [
      if (p.endsWith('/super-course/')) _super,
      if (p.endsWith('/product/course/'))
        {
          'id': 21,
          'name_farsi': 'دوره معمولی',
          'course_price': 1000,
          'category': {'id': 1, 'name_farsi': 'تکنیک'},
        },
    ],
  });
});

Future<void> _show(WidgetTester t, Widget page) async {
  SharedPreferences.setMockInitialValues({'auth_token': 'x'});
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(BlocProvider(
      create: (_) => CartBloc(), child: MaterialApp(home: page)));
  for (int i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  setUp(() {
    _price = 5000000;
    _posted.clear();
  });

  testWidgets('فهرستِ مشترک با قیمتِ خودش', (t) async {
    await http.runWithClient(() async {
      await _show(t, const CoursesPage());
      expect(find.text('مسیرهای آموزشی'), findsNothing);
      expect(find.text('4,500,000 تومان'), findsOneWidget);
      final sup = t.getTopRight(find.text('دوره قهرمانان'));
      final normal = t.getTopRight(find.text('دوره معمولی'));
      expect(sup.dx, normal.dx);
      expect(sup.dy, lessThan(normal.dy));
    }, () => _client);
  });

  testWidgets('صفحه: قیمت، دکمه‌ی سبد و دوره‌های داخلش', (t) async {
    await http.runWithClient(() async {
      await _show(t, const SuperCoursePage(idOrSlug: '7'));
      expect(find.text('4,500,000 تومان'), findsOneWidget);
      expect(find.text('افزودن به سبد'), findsOneWidget);
      expect(find.text('دریبل پایه'), findsOneWidget);
    }, () => _client);
  });

  testWidgets('تا سرور قیمت ندهد دکمه‌ی خرید نیست', (t) async {
    _price = null;
    await http.runWithClient(() async {
      await _show(t, const SuperCoursePage(idOrSlug: '7'));
      expect(find.text('افزودن به سبد'), findsNothing);
    }, () => _client);
  });

  testWidgets('افزودن و تغییرِ تعداد شناسه را به‌عنوانِ دوره‌ی جامع می‌فرستد',
      (t) async {
    await http.runWithClient(() async {
      await _show(t, const SizedBox());
      final context = t.element(find.byType(SizedBox).first);
      await CartService.addCourseToCart(context, 7, 1, superCourse: true);
      await CartService.updateQuantity(context, 3, null, 7, 2,
          superCourse: true);
      expect(_posted, [
        {'super_course': 7, 'quantity': 1},
        {'quantity': 2, 'product': null, 'course': null, 'super_course': 7},
      ]);
    }, () => _client);
  });

  test('آیتمِ سبد با قیمتِ دوره‌ی جامع حساب می‌شود', () {
    final item = CartItemFromBackend.fromJson(
        {'id': 3, 'quantity': 1, 'super_course': _super});
    expect(item.isSuperCourse, isTrue);
    expect(item.course!.courseName, 'دوره قهرمانان');
    expect(item.discountedLineTotal, 4500000);
  });
}
