import 'package:animated_notch_bottom_bar/animated_notch_bottom_bar/animated_notch_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/bloc/product/product_bloc.dart';
import 'package:persian_ball/views/screens/page_switcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // پکیجِ منو بالای ۵۰۰ پیکسل نوارش را ۵۰۰ پیکسلی می‌کشد
  for (final double width in [390, 600, 1000]) {
    testWidgets('عرضِ $width: آیکن‌های منو داخلِ نوارِ وسط‌چین‌اند', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = Size(width, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await http.runWithClient(() async {
        await t.pumpWidget(MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => CartBloc()),
            BlocProvider(create: (_) => ProductBloc()),
          ],
          child: MaterialApp(home: PageSwitcher()),
        ));
        await t.pump(const Duration(seconds: 1));
      }, () => MockClient((_) async => http.Response('{}', 500)));

      final menu = find.byType(AnimatedNotchBottomBar);
      final bar = t.getRect(find.descendant(
          of: menu,
          matching: find.byWidgetPredicate((w) =>
              w is CustomPaint &&
              '${w.painter.runtimeType}' == 'BottomBarPainter')));
      expect(bar.center.dx, closeTo(width / 2, 0.5));
      final icons = find.descendant(of: menu, matching: find.byType(Icon));
      expect(icons, findsNWidgets(4));
      for (int i = 0; i < 4; i++) {
        final icon = t.getRect(icons.at(i));
        expect(icon.left, greaterThan(bar.left));
        expect(icon.right, lessThan(bar.right));
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
    });
  }
}
