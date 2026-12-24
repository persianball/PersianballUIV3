import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/services/account_service.dart';
import 'package:persian_ball/views/screens/account_security_page.dart';
import 'package:persian_ball/views/screens/forgot_password_page.dart';

/// سرورِ ساختگی: درخواست‌ها را نگه می‌دارد و پاسخ‌ها را به‌ترتیب می‌دهد؛
/// وقتی پاسخی نمانده باشد ۲۰۱.
class _Server {
  _Server([List<(int, String)> responses = const []])
      : _responses = [...responses];

  final List<(int, String)> _responses;
  final requests = <http.Request>[];

  late final client = MockClient((req) async {
    requests.add(req);
    final (status, body) =
        _responses.isEmpty ? (201, '{}') : _responses.removeAt(0);
    return http.Response.bytes(utf8.encode(body), status);
  });

  AccountService service({String? token = 'test-token'}) =>
      AccountService(client: client, token: () async => token);

  List<String> get paths => [for (final r in requests) r.url.path];
  Object? get lastBody => jsonDecode(requests.last.body);
}

void main() {
  group('بازیابی رمز', () {
    test('قدمِ ۱: ایمیل یا موبایل با رقمِ لاتین و بدونِ توکن فرستاده می‌شود',
        () async {
      final s = _Server();
      final r = await s.service().requestPasswordReset(' user@test.com ');
      expect(r.success, isTrue);
      expect(s.requests.single.method, 'POST');
      expect(s.requests.single.url.host, 'pball.ah8ad3.ir');
      expect(s.paths, ['/v1/user/forget/']);
      expect(s.lastBody, {'email': 'user@test.com'});
      expect(s.requests.single.headers.containsKey('Authorization'), isFalse);

      await s.service().requestPasswordReset('۰۹۱۲ ۳۴۵ ۶۷۸۹');
      expect(s.lastBody, {'mobile_number': '09123456789'});
    });

    test('قدمِ ۲: کد با رقمِ لاتین تأیید می‌شود', () async {
      final s = _Server();
      final r = await s
          .service()
          .verifyResetCode(destination: '09123456789', code: '۱۲۳۴۵');
      expect(r.success, isTrue);
      expect(s.paths, ['/v1/user/code/verify/']);
      expect(s.lastBody, {'mobile_number': '09123456789', 'code': '12345'});
    });

    test('قدمِ ۳: رمز همان‌طور که تایپ شده فرستاده می‌شود', () async {
      final s = _Server();
      final r = await s.service().setNewPassword(
          destination: 'user@test.com', newPassword: 'رمز ۱۲۳ x');
      expect(r.success, isTrue);
      expect(s.paths, ['/v1/user/forget/setpassword/']);
      expect(s.lastBody, {'email': 'user@test.com', 'password': 'رمز ۱۲۳ x'});
    });

    test('ورودیِ نادرست اصلاً به سرور نمی‌رود', () async {
      final s = _Server();
      final service = s.service();
      final results = [
        await service.requestPasswordReset('  '),
        await service.requestPasswordReset('someone'),
        await service.verifyResetCode(destination: 'a@b.ir', code: '12'),
        await service.setNewPassword(destination: 'a@b.ir', newPassword: '123'),
      ];
      expect(results.map((r) => r.success), everyElement(isFalse));
      expect(s.requests, isEmpty);
    });
  });

  group('تغییر رمز', () {
    test('مسیر، بدنه و توکن', () async {
      final s = _Server();
      final r = await s
          .service()
          .changePassword(oldPassword: 'oldpass1', newPassword: 'newpass1');
      expect(r.success, isTrue);
      expect(s.paths, ['/v1/user/change-password/']);
      expect(s.lastBody,
          {'old_password': 'oldpass1', 'new_password': 'newpass1'});
      expect(s.requests.single.headers['Authorization'], 'token test-token');
    });

    test('ورودیِ نادرست یا نبودِ توکن به سرور نمی‌رود', () async {
      final s = _Server();
      final results = [
        await s
            .service()
            .changePassword(oldPassword: '', newPassword: 'secret123'),
        await s.service().changePassword(
            oldPassword: 'secret123', newPassword: 'secret123'),
        await s
            .service()
            .changePassword(oldPassword: 'secret123', newPassword: '123'),
        await s
            .service(token: null)
            .changePassword(oldPassword: 'oldpass1', newPassword: 'newpass1'),
      ];
      expect(results.map((r) => r.success), everyElement(isFalse));
      expect(s.requests, isEmpty);
    });
  });

  group('پیامِ خطا', () {
    Future<String> errorFor(int status, String body) async {
      final r = await _Server([(status, body)])
          .service()
          .changePassword(oldPassword: 'oldpass1', newPassword: 'newpass1');
      expect(r.success, isFalse);
      return r.message;
    }

    test('متنِ فارسیِ سرور بدونِ نامِ فیلد نشان داده می‌شود', () async {
      expect(await errorFor(400, '{"old_password":["رمز فعلی اشتباه است"]}'),
          'رمز فعلی اشتباه است');
      expect(await errorFor(400, '{"code":"x","messages":"رمز ساده است"}'),
          'رمز ساده است');
      expect(await errorFor(401, '{"detail":"توکن نامعتبر است."}'),
          'توکن نامعتبر است.');
    });

    test('متنِ انگلیسی، کدِ خطا یا بدنه‌ی خالی به فارسی تبدیل می‌شود',
        () async {
      const fallback = 'رمز عبور تغییر نکرد. رمز فعلی و رمز جدید را بررسی کنید';
      expect(await errorFor(400, '{"code":"invalid_password"}'), fallback);
      expect(await errorFor(400, '{"messages":"Wrong password"}'), fallback);
      expect(await errorFor(400, ''), fallback);
      expect(await errorFor(429, '{"detail":"Request was throttled."}'),
          'درخواست‌ها زیاد است؛ کمی بعد دوباره امتحان کن');
    });

    test('صفحه‌ی خطای جنگو به کاربر نمی‌رسد', () async {
      expect(
          await errorFor(500,
              '<!DOCTYPE html><html><title>KeyError at /v1/user/</title></html>'),
          'خطای سرور (500)');
    });

    test('قطعیِ شبکه', () async {
      final service = AccountService(
          client: MockClient((_) async => throw http.ClientException('down')));
      final r = await service.requestPasswordReset('user@test.com');
      expect(r.success, isFalse);
      expect(r.message, contains('ارتباط با سرور برقرار نشد'));
    });
  });

  testWidgets('صفحه‌ی بازیابی: با ردِ رمز، کدِ مصرف‌شده دوباره نمی‌رود',
      (t) async {
    final s = _Server([
      (201, '{}'),
      (400, '{"code":"invalid"}'),
      (201, '{}'),
      (400, '{"password":["این رمز خیلی ساده است"]}'),
    ]);
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ForgotPasswordPage(service: s.service()))),
          child: const Text('باز کن'),
        ),
      ),
    ));
    Future<void> tap(String label) async {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    await tap('باز کن');
    await t.enterText(find.byType(TextField), '۰۹۱۲۳۴۵۶۷۸۹');
    await tap('ارسال کد بازیابی');

    // کدِ نادرست: هنوز جایی برای رمز نیست
    await t.enterText(find.byType(TextField).last, '۱۱۱۱۱');
    await tap('تأیید کد');
    expect(find.text('رمز جدید'), findsNothing);

    await t.enterText(find.byType(TextField).last, '۱۲۳۴۵');
    await tap('تأیید کد');
    await t.enterText(find.byType(TextField).last, 'simple1');
    await tap('ثبت رمز جدید');
    expect(find.byType(ForgotPasswordPage), findsOneWidget);

    await t.enterText(find.byType(TextField).last, 'better-pass');
    await tap('ثبت رمز جدید');
    expect(find.byType(ForgotPasswordPage), findsNothing);

    expect(s.paths, [
      '/v1/user/forget/',
      '/v1/user/code/verify/',
      '/v1/user/code/verify/',
      '/v1/user/forget/setpassword/',
      '/v1/user/forget/setpassword/',
    ]);
    expect(s.lastBody,
        {'mobile_number': '09123456789', 'password': 'better-pass'});
  });

  testWidgets('صفحه‌ی امنیت: خطای سرور دیده می‌شود و فیلدها پاک نمی‌شوند',
      (t) async {
    final s = _Server([(400, '{"old_password":["رمز فعلی اشتباه است"]}')]);
    await t.pumpWidget(
        MaterialApp(home: AccountSecurityPage(service: s.service())));
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'oldpass1');
    await t.enterText(fields.at(1), 'newpass1');
    await t.enterText(fields.at(2), 'newpass1');
    await t.tap(find.text('ثبت رمز جدید'));
    await t.pump();
    await t.pump();

    expect(find.text('رمز فعلی اشتباه است'), findsOneWidget);
    expect(find.text('رمز عبور تغییر کرد'), findsNothing);
    expect(t.widget<TextField>(fields.at(0)).controller!.text, 'oldpass1');
  });
}
