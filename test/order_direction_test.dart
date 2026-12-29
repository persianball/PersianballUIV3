// «#» سمتِ چپِ شماره‌ی سفارش و منفی سمتِ چپِ مبلغ می‌ماند.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/utils/ThousandsFormatter.dart';
import 'package:persian_ball/views/screens/order_detail_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('عددِ منفی ویرگولِ اضافه ندارد', () {
    expect(thousandSeparator(-272000), '\u2066−272,000\u2069');
    expect(thousandSeparator(-5000), '\u2066−5,000\u2069');
    expect(thousandSeparator(272000), '272,000');
  });

  testWidgets('جزئیاتِ سفارش', (t) async {
    SharedPreferences.setMockInitialValues({'auth_token': 'x'});
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = MockClient((_) async => http.Response.bytes(
        utf8.encode(jsonEncode({
          'id': 2097,
          'order_status': 'paid',
          'delivery_method': 'post',
          'created_at': '2025-09-11T14:18:06+03:30',
          'price': {'price': 7500000, 'discounted_price': 272000},
          'order_items': [],
        })),
        200));
    await http.runWithClient(() async {
      await t.pumpWidget(const MaterialApp(
          home: Directionality(
              textDirection: TextDirection.rtl,
              child: OrderDetailPage(orderId: 2097))));
      for (int i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.text('سفارش \u2066#2097\u2069'), findsOneWidget);
      expect(find.text('\u2066−272,000\u2069 تومان'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
    }, () => client);
  });
}
