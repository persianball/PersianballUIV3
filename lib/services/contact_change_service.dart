// lib/services/contact_change_service.dart
//
// عوض‌کردنِ موبایل یا ایمیلِ حساب. POST /v1/user/ این دو را بی‌صدا نادیده
// می‌گیرد (پاسخِ موفق می‌دهد ولی مقدارِ قبلی می‌ماند)؛ راهِ درستِ بک‌اند
// دو قدم دارد:
//   ۱) POST /v1/user/change-verification/         {mobile_number|email, password}
//      → کد به مقصدِ تازه فرستاده می‌شود
//   ۲) POST /v1/user/change-verification/verify/  {verification_code, mobile_number|email}
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:persian_ball/constant/urls.dart';
import 'package:persian_ball/services/auth_service.dart';
import 'package:persian_ball/utils/api_error.dart';
import 'package:persian_ball/utils/digits.dart';

enum ContactKind {
  mobile('mobile_number', 'شماره موبایل'),
  email('email', 'ایمیل');

  const ContactKind(this.field, this.label);

  /// نامِ فیلد در بک‌اند
  final String field;
  final String label;

  /// رقمِ لاتین و بدونِ فاصله، همان شکلی که سرور ذخیره می‌کند.
  String normalize(String input) => normalizeCode(input);

  /// null یعنی درست است.
  String? validate(String input) {
    final v = normalize(input);
    final ok = this == ContactKind.mobile
        ? RegExp(r'^09\d{9}$').hasMatch(v)
        : RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
    if (ok) return null;
    return this == ContactKind.mobile
        ? 'شماره باید ۱۱ رقم باشد و با ۰۹ شروع شود'
        : 'ایمیل را کامل وارد کن';
  }
}

class ContactChangeService {
  ContactChangeService({http.Client? client, Future<String?> Function()? token})
      : _client = client,
        _token = token ?? AuthService.getToken;

  final http.Client? _client;
  final Future<String?> Function() _token;

  /// قدمِ ۱: فرستادنِ کد به مقصدِ تازه. خطا → [ApiError].
  Future<void> requestCode(ContactKind kind, String value, String password) =>
      _post('/v1/user/change-verification/',
          {kind.field: kind.normalize(value), 'password': password});

  /// قدمِ ۲: تأییدِ کد.
  Future<void> confirm(ContactKind kind, String value, String code) =>
      _post('/v1/user/change-verification/verify/', {
        'verification_code': normalizeCode(code),
        kind.field: kind.normalize(value),
      });

  Future<void> _post(String path, Map<String, String> body) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const ApiError(
          status: 401, message: 'برای این کار باید وارد حساب شوی');
    }
    final http.Response res;
    try {
      res = await (_client?.post ?? http.post)(
        Uri.parse('${URLs.origin}$path'),
        headers: {
          'Authorization': 'token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );
    } catch (_) {
      throw const ApiError(status: 0, message: 'ارتباط با سرور برقرار نشد');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    final text = utf8.decode(res.bodyBytes, allowMalformed: true);
    throw ApiError(
      status: res.statusCode,
      message: _knownCode(text) ??
          ApiError.fromResponse(res.statusCode, text).message,
    );
  }

  static String? _knownCode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) return null;
      return switch (decoded['code']) {
        'email_exists' => 'این ایمیل قبلاً برای حساب دیگری ثبت شده است',
        'mobile_exists' ||
        'mobile_number_exists' =>
          'این شماره موبایل قبلاً برای حساب دیگری ثبت شده است',
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }
}
