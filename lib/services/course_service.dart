// lib/services/course_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:persian_ball/constant/urls.dart';
import 'package:persian_ball/core/timed_cache.dart';
import 'package:persian_ball/models/course_models.dart';
import 'package:persian_ball/models/course_detail_model.dart';
import 'package:flutter/widgets.dart';
import 'package:persian_ball/services/auth_service.dart';

/// نکته‌ی مهم: سرور پاسخ‌ها را با `Content-Type: application/json` و
/// **بدون charset** برمی‌گرداند. در این حالت پکیجِ http مقدار `res.body` را
/// با latin-1 دیکد می‌کند و همه‌ی متن‌های فارسی (عنوان و توضیح دوره) خراب
/// می‌شوند؛ برای همین همه‌جا از `utf8.decode(res.bodyBytes)` استفاده می‌شود.
class CourseService {
  /// دسته‌ی «دوره» در بک‌اند. بدون این فیلتر، آیتم‌هایی مثل کلاس حضوری و
  /// پشتیبانی هم داخل لیست دوره‌ها می‌آیند.
  static const int courseCategory = 1;

  /// دسته‌ی «کلاس» (حضوری، با زمان و مکان). همان endpointِ دوره‌هاست.
  static const int classCategory = CourseDetailResponse.classCategoryId;

  static Future<CoursesResponse> fetchCourses(
      {String? nextPageUrl, int category = courseCategory}) async {
    // لینکِ صفحه‌ی بعدی خودش پارامتر category را همراه دارد.
    final uri = nextPageUrl != null && nextPageUrl.isNotEmpty
        ? Uri.parse(nextPageUrl)
        : Uri.parse(
            '${URLs.baseUrl}v2/product/course/?category=$category');

    final res = await http.get(uri).timeout(const Duration(seconds: 25));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return CoursesResponse.fromJson(data);
    }
    throw Exception('خطا در دریافت لیست دوره‌ها (${res.statusCode})');
  }

  static final TimedCache<int, CourseDetailResponse> _detailCache =
      TimedCache();

  static void clearCache() => _detailCache.clear();

  /// جزییاتِ دوره؛ بازدیدِ دوباره در چند دقیقه از حافظه می‌آید.
  static Future<CourseDetailResponse> fetchCourseDetail(
          {required int id, bool refresh = false}) =>
      _detailCache.get(id, () => _loadCourseDetail(id), refresh: refresh);

  static Future<CourseDetailResponse> _loadCourseDetail(int id) async {
    final uri = Uri.parse('${URLs.baseUrl}v2/product/course/$id/');
    final res = await http.get(uri).timeout(const Duration(seconds: 25));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return CourseDetailResponse.fromJson(data);
    }
    throw Exception('خطا در دریافت جزییات دوره (${res.statusCode})');
  }

  static Future<MyCoursesResponse> fetchUserCourses(BuildContext context,
      {String? nextPageUrl}) async {
    final token = await AuthService.getToken();
    if (token == null || token.isEmpty) throw Exception('توکن ورود یافت نشد');
    final uri = nextPageUrl != null && nextPageUrl.isNotEmpty
        ? Uri.parse(nextPageUrl)
        : Uri.parse('${URLs.baseUrl}v1/course/user-course/');
    final res = await http.get(uri, headers: {
      'Authorization': 'token $token',
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 25));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return MyCoursesResponse.fromJson(data);
    }
    throw Exception('خطا در دریافت لیست دوره‌های کاربر (${res.statusCode})');
  }

  /// یک دوره‌ی خریداری‌شده، یا null. فهرست صفحه‌بندی دارد؛ تا پیدا شدن جلو
  /// می‌رویم.
  static Future<MyCourse?> findUserCourse(
      BuildContext context, int courseId) async {
    String? next;
    do {
      final page = await fetchUserCourses(context, nextPageUrl: next);
      for (final c in page.results) {
        if (c.courseId == courseId) return c;
      }
      next = page.next;
    } while (next != null && next.isNotEmpty && context.mounted);
    return null;
  }
}