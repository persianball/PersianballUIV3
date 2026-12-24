import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/services/contact_change_service.dart';
import 'package:persian_ball/views/widgets/modals/contact_change_sheet.dart';

void main() {
  test('اعتبارسنجی: رقمِ فارسی پذیرفته و لاتین می‌شود', () {
    expect(ContactKind.mobile.validate('۰۹۱۲۳۴۵۶۷۸۹'), isNull);
    expect(ContactKind.mobile.normalize('۰۹۱۲ ۳۴۵ ۶۷۸۹'), '09123456789');
    expect(ContactKind.mobile.validate('912345'), isNotNull);
    expect(ContactKind.email.validate('a@b.ir'), isNull);
    expect(ContactKind.email.validate('a@b'), isNotNull);
  });

  testWidgets('شماره + رمز، بعد کد، بعد مقدارِ تأییدشده', (t) async {
    final calls = <(String, Map<String, dynamic>)>[];
    bool wrongPassword = true;
    final service = ContactChangeService(
      token: () async => 'test-token',
      client: MockClient((req) async {
        calls.add((req.url.path, jsonDecode(req.body) as Map<String, dynamic>));
        if (wrongPassword) {
          wrongPassword = false;
          return http.Response.bytes(
              utf8.encode('{"code":"x","messages":"رمز اشتباه است"}'), 400);
        }
        return http.Response('{}', 201);
      }),
    );
    String? result;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showContactChangeSheet(
                context,
                kind: ContactKind.mobile,
                service: service),
            child: const Text('باز کن'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('باز کن'));
    await t.pumpAndSettle();

    // شماره‌ی ناقص اصلاً فرستاده نمی‌شود
    await t.enterText(find.byType(TextField).first, '0912');
    await t.tap(find.text('فرستادنِ کد'));
    await t.pumpAndSettle();
    expect(calls, isEmpty);

    await t.enterText(find.byType(TextField).first, '۰۹۱۲۳۴۵۶۷۸۹');
    await t.enterText(find.byType(TextField).last, 'sample-pass');
    await t.tap(find.text('فرستادنِ کد'));
    await t.pumpAndSettle();
    expect(find.text('رمز اشتباه است'), findsOneWidget);
    expect(find.text('تأیید و ثبت'), findsNothing);

    await t.tap(find.text('فرستادنِ کد'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '۱۲۳۴۵');
    await t.tap(find.text('تأیید و ثبت'));
    await t.pumpAndSettle();

    expect(result, '09123456789');
    expect(calls.last.$1, '/v1/user/change-verification/verify/');
    expect(calls.last.$2,
        {'verification_code': '12345', 'mobile_number': '09123456789'});
    expect(calls.first.$2,
        {'mobile_number': '09123456789', 'password': 'sample-pass'});
  });
}
