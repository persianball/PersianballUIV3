// آدرسِ مرورگر با تبِ فعلی یکی است، بدونِ ساختنِ دوباره‌ی صفحه‌ها.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/bloc/login/login_bloc.dart';
import 'package:persian_ball/bloc/product/product_bloc.dart';
import 'package:persian_ball/core/app_router.dart';
import 'package:persian_ball/core/main_tabs.dart';
import 'package:persian_ball/views/screens/catalog_page.dart';
import 'package:persian_ball/views/screens/courses_page.dart';
import 'package:persian_ball/views/screens/home_page.dart';
import 'package:persian_ball/views/screens/page_switcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _nav = GlobalKey<NavigatorState>();

Future<void> _app(WidgetTester t, String url, List<String> urls,
    Future<void> Function() body) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.defaultRouteNameTestValue = url;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearDefaultRouteNameTestValue);
  final messenger = t.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.navigation, (c) async {
    if (c.method == 'routeInformationUpdated') {
      urls.add((c.arguments as Map)['uri'] as String);
    }
    return null;
  });
  addTearDown(() =>
      messenger.setMockMethodCallHandler(SystemChannels.navigation, null));
  await http.runWithClient(() async {
    await t.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CartBloc()),
        BlocProvider(create: (_) => ProductBloc()),
        BlocProvider(create: (_) => LoginBloc()),
      ],
      child: MaterialApp(
        navigatorKey: _nav,
        onGenerateRoute: (s) => s.name == '/x'
            ? MaterialPageRoute(
                builder: (_) => const Text('x'), settings: s)
            : AppRouter.onGenerateRoute(s),
        onGenerateInitialRoutes: AppRouter.initialRoutes,
      ),
    ));
    await _settle(t);
    await body();
  }, () => MockClient((_) async => http.Response('{}', 500)));
}

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  test('آدرس → تب', () {
    expect(MainTabs.indexOf('/'), MainTabs.home);
    expect(MainTabs.indexOf('/courses'), MainTabs.courses);
    expect(MainTabs.indexOf('/store/'), MainTabs.store);
    expect(MainTabs.indexOf('/course/4'), isNull);
    expect(MainTabs.indexOf('/catalog'), isNull);
  });

  testWidgets('باز کردنِ مستقیمِ /courses فقط همان تب را می‌سازد', (t) async {
    final urls = <String>[];
    await _app(t, '/courses', urls, () async {
      expect(find.byType(PageSwitcher), findsOneWidget);
      expect(find.byType(CoursesPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
      expect(urls.last, '/courses');
    });
  });

  testWidgets('تعویضِ تب، صفحه‌ی داخلی و برگشت', (t) async {
    final urls = <String>[];
    await _app(t, '/', urls, () async {
      await t.tap(find.text('دوره‌ها').first);
      await _settle(t);
      expect(urls.last, '/courses');
      final courses = t.state(find.byType(CoursesPage));

      _nav.currentState!.pushNamed('/x');
      await _settle(t);
      expect(urls.last, '/x');
      _nav.currentState!.pop();
      await _settle(t);
      expect(urls.last, '/courses');

      await t.tap(find.text('فروشگاه').first);
      await _settle(t);
      expect(urls.last, '/store');
      expect(find.byType(CatalogPage), findsOneWidget);

      // دکمه‌ی برگشت: فروشگاه ← دوره‌ها ← خانه
      await t.binding.handlePopRoute();
      await _settle(t);
      expect(urls.last, '/courses');
      expect(t.state(find.byType(CoursesPage)), same(courses));
      await t.binding.handlePopRoute();
      await _settle(t);
      expect(urls.last, '/home');
    });
  });

  testWidgets('آدرسِ تب از صفحه‌ی داخلی، پوسته‌ی دوم نمی‌سازد', (t) async {
    final urls = <String>[];
    await _app(t, '/x', urls, () async {
      expect(MainTabs.open(_nav.currentState!, '/store'), isTrue);
      await _settle(t);
      expect(urls.last, '/store');
      expect(find.byType(PageSwitcher, skipOffstage: false), findsOneWidget);
      expect(find.text('x'), findsNothing);
      expect(MainTabs.open(_nav.currentState!, '/course/4'), isFalse);
    });
  });
}
