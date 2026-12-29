// بعد از ثبت‌نام: شماره چپ‌به‌راست، کد چپ‌به‌راست، و ورود و رفتن به پروفایل.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/bloc/login/login_bloc.dart';
import 'package:persian_ball/bloc/product/product_bloc.dart';
import 'package:persian_ball/core/app_router.dart';
import 'package:persian_ball/services/auth_service.dart';
import 'package:persian_ball/views/screens/login_page.dart';
import 'package:persian_ball/views/screens/otp_verification_page.dart';
import 'package:persian_ball/views/screens/profile_page.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<List<String>> _verify(WidgetTester t, {required int loginStatus}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final calls = <String>[];
  final client = MockClient((r) async {
    if (r.url.path.endsWith('/user/code/verify/')) {
      calls.add('verify ${jsonDecode(r.body)['code']}');
      return http.Response('{}', 201);
    }
    if (r.url.path.endsWith('/user/login/')) {
      calls.add('login ${jsonDecode(r.body)['username']}');
      return http.Response(
          loginStatus == 200 ? '{"token":"abc"}' : '{"detail":"no"}',
          loginStatus);
    }
    return http.Response('{}', 500);
  });
  await http.runWithClient(() async {
    await t.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CartBloc()),
        BlocProvider(create: (_) => ProductBloc()),
        BlocProvider(create: (_) => LoginBloc()),
      ],
      child: MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const OTPVerificationPage(
          destination: '09901234516',
          isEmail: false,
          mobileNumber: '09901234516',
          username: 'ali',
          password: 'secret123',
        ),
      ),
    ));
    await _settle(t);

    final number = t
        .widgetList<RichText>(find.byType(RichText))
        .map((w) => w.text.toPlainText())
        .firstWhere((s) => s.contains('کد یکبار مصرف'));
    expect(number, contains('\u20660990*****16\u2069'));
    expect(Directionality.of(t.element(find.byType(PinCodeTextField))),
        TextDirection.ltr);

    // صفحه‌کلیدِ فارسی
    await t.enterText(find.byType(EditableText), '۱۲۳۴۵');
    await _settle(t);
  }, () => client);
  return calls;
}

void main() {
  testWidgets('کدِ درست: ورود با همان حساب و رفتن به پروفایل', (t) async {
    final calls = await _verify(t, loginStatus: 200);
    expect(calls, ['verify 12345', 'login ali']);
    expect(await AuthService.getToken(), 'abc');
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(OTPVerificationPage), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });

  testWidgets('اگر ورود نشد: صفحه‌ی ورود', (t) async {
    await _verify(t, loginStatus: 400);
    expect(await AuthService.getToken(), isNull);
    expect(find.byType(LoginPage), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });
}
