// lib/services/account_service.dart
//
// مدیریت حساب: تغییر رمز، بازیابی رمز و حذف حساب.
//
// تغییر رمز (نیازمندِ توکن):
//   POST /v1/user/change-password/     {old_password, new_password}
//
// بازیابی رمز، سه قدمِ بدونِ توکن. مقصد یکی از email یا mobile_number است:
//   ۱) POST /v1/user/forget/              {مقصد}            → کد فرستاده می‌شود
//   ۲) POST /v1/user/code/verify/         {مقصد, code}
//   ۳) POST /v1/user/forget/setpassword/  {مقصد, password}
// قدمِ ۳ کد نمی‌گیرد؛ پس قدمِ ۲ باید پیش از آن موفق شده باشد.
//
// حذف حساب: مسیرِ /v1/user/delete/ در swagger نیست و ۴۰۱ِ آن از
// /v1/user/{username}/ می‌آید که POST ندارد؛ باید با بک‌اند روشن شود.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:persian_ball/constant/urls.dart';
import 'package:persian_ball/services/auth_service.dart';
import 'package:persian_ball/utils/api_error.dart';
import 'package:persian_ball/utils/digits.dart';

class AccountActionResult {
  final bool success;
  final String message;

  const AccountActionResult({required this.success, required this.message});

  const AccountActionResult.failure(this.message) : success = false;
}

class AccountService {
  AccountService({http.Client? client, Future<String?> Function()? token})
      : _client = client,
        _token = token ?? AuthService.getToken;

  final http.Client? _client;
  final Future<String?> Function() _token;

  static const int minPasswordLength = 6;

  /// قدمِ ۱ بازیابی: فرستادنِ کد به ایمیل یا موبایل.
  Future<AccountActionResult> requestPasswordReset(String destination) async {
    if (destination.trim().isEmpty) {
      return const AccountActionResult.failure(
          'ایمیل یا شماره موبایل را وارد کنید');
    }
    final dest = _destinationField(destination);
    if (dest == null) return _badDestination;
    return _post(
      '/v1/user/forget/',
      dest,
      success: 'کد بازیابی ارسال شد',
      failure: 'ارسال کد ناموفق بود. ایمیل یا شماره موبایل را بررسی کنید',
    );
  }

  /// قدمِ ۲ بازیابی: تأییدِ کد.
  Future<AccountActionResult> verifyResetCode({
    required String destination,
    required String code,
  }) async {
    final dest = _destinationField(destination);
    if (dest == null) return _badDestination;
    final cleanCode = normalizeCode(code);
    if (cleanCode.length < 4) {
      return const AccountActionResult.failure('کد واردشده معتبر نیست');
    }
    return _post(
      '/v1/user/code/verify/',
      {...dest, 'code': cleanCode},
      success: 'کد تأیید شد. رمز جدید را وارد کنید',
      failure: 'کد واردشده درست نیست یا منقضی شده است',
    );
  }

  /// قدمِ ۳ بازیابی: ثبتِ رمزِ جدید، بعد از موفقیتِ [verifyResetCode].
  Future<AccountActionResult> setNewPassword({
    required String destination,
    required String newPassword,
  }) async {
    final dest = _destinationField(destination);
    if (dest == null) return _badDestination;
    if (newPassword.length < minPasswordLength) {
      return const AccountActionResult.failure(
          'رمز عبور باید حداقل ۶ کاراکتر باشد');
    }
    return _post(
      '/v1/user/forget/setpassword/',
      {...dest, 'password': newPassword},
      success: 'رمز عبور تغییر کرد. با رمز جدید وارد شوید',
      failure: 'رمز جدید ثبت نشد. رمز دیگری انتخاب کنید یا دوباره کد بگیرید',
    );
  }

  /// تغییر رمز کاربر واردشده
  Future<AccountActionResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (oldPassword.isEmpty) {
      return const AccountActionResult.failure('رمز فعلی را وارد کنید');
    }
    if (newPassword.length < minPasswordLength) {
      return const AccountActionResult.failure(
          'رمز جدید باید حداقل ۶ کاراکتر باشد');
    }
    if (oldPassword == newPassword) {
      return const AccountActionResult.failure(
          'رمز جدید باید با رمز فعلی متفاوت باشد');
    }
    final token = await _token();
    if (token == null || token.isEmpty) {
      return const AccountActionResult.failure('ابتدا وارد حساب خود شوید');
    }
    return _post(
      '/v1/user/change-password/',
      {'old_password': oldPassword, 'new_password': newPassword},
      token: token,
      success: 'رمز عبور تغییر کرد',
      failure: 'رمز عبور تغییر نکرد. رمز فعلی و رمز جدید را بررسی کنید',
    );
  }

  static const _badDestination =
      AccountActionResult.failure('ایمیل یا شماره موبایل درست نیست');

  /// ورودیِ کاربر → فیلدِ بک‌اند؛ null یعنی نه ایمیل است نه موبایل.
  static Map<String, String>? _destinationField(String input) {
    final v = normalizeCode(input);
    if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return {'email': v};
    if (RegExp(r'^\+?\d{10,15}$').hasMatch(v)) return {'mobile_number': v};
    return null;
  }

  Future<AccountActionResult> _post(
    String path,
    Map<String, String> body, {
    required String success,
    required String failure,
    String? token,
  }) async {
    final http.Response res;
    try {
      res = await (_client?.post ?? http.post)(
        Uri.parse('${URLs.origin}$path'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'token $token',
        },
        body: jsonEncode(body),
      );
    } catch (_) {
      return const AccountActionResult.failure(
          'ارتباط با سرور برقرار نشد. اینترنت خود را بررسی کنید');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return AccountActionResult(success: true, message: success);
    }
    return AccountActionResult.failure(_errorMessage(res, failure));
  }

  /// متنِ فارسیِ سرور بدونِ نامِ فیلد؛ اگر سرور متنِ فارسی نداد (کدِ خطا، متنِ
  /// انگلیسی یا صفحه‌ی HTML)، [fallback] یا توضیحِ خودِ وضعیت.
  static String _errorMessage(http.Response res, String fallback) {
    final error = ApiError.fromResponse(
        res.statusCode, utf8.decode(res.bodyBytes, allowMalformed: true));
    final statusText = ApiError.fromResponse(res.statusCode, '').message;
    if (res.statusCode >= 500 || error.isHtml) return statusText;
    final persian = error.message
        .split('\n')
        .map((l) => l.replaceFirst(RegExp(r'^\w+: '), ''))
        .where((l) => RegExp(r'[\u0600-\u06FF]').hasMatch(l))
        .join('\n');
    // وقتی سرور چیزی نگفته، ApiError همان متنِ وضعیت را می‌دهد
    if (persian.isNotEmpty && persian != statusText) return persian;
    return const {401, 403, 429}.contains(res.statusCode)
        ? statusText
        : fallback;
  }

  /// حذف حساب کاربری. یادداشتِ بالای فایل را ببین.
  static Future<AccountActionResult> deleteAccount() async {
    final token = await AuthService.getToken();
    if (token == null || token.isEmpty) {
      return const AccountActionResult(
          success: false, message: 'ابتدا وارد حساب خود شوید');
    }
    try {
      final res = await http.post(
        Uri.parse('${URLs.baseUrl}/v1/user/delete/'),
        headers: {
          'Authorization': 'token $token',
          'Content-Type': 'application/json',
        },
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await AuthService.logout();
        return const AccountActionResult(
            success: true, message: 'حساب کاربری شما حذف شد');
      }
      return AccountActionResult(
          success: false, message: 'حذف حساب ناموفق بود (${res.statusCode})');
    } catch (e) {
      return const AccountActionResult(
          success: false, message: 'خطا در ارتباط با سرور');
    }
  }
}
