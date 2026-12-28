// lib/core/deep_link_resolver.dart
//
// تبدیل لینک ورودی به روت داخلی اپ.
//
// دو شکل لینک پشتیبانی می‌شود:
//   ۱) اسکیم اختصاصی:  persianball://product/12
//   ۲) لینک وب هاست‌های مجاز: http://2.144.27.195:8000/product/12
//
// هر لینکی که هاستش در URLs.deepLinkHosts نباشد یا مسیرش جزو روت‌های اپ نباشد
// (مثل /media/... یا /v2/product/...) نادیده گرفته می‌شود تا اپ بی‌دلیل باز نشود.
import 'package:persian_ball/constant/urls.dart';

class DeepLinkResolver {
  /// روت‌های ثابت اپ
  static const Set<String> _staticRoutes = {
    '/',
    '/home',
    '/courses',
    '/store',
    '/profile',
    '/login',
    '/cart',
    '/orders',
    '/addresses',
    '/notifications',
    '/catalog',
    '/account-security',
    '/terms',
    '/privacy',
    '/about',
    '/support',
  };

  /// روت‌های پویا: /product/<id> و /course/<id>
  static final RegExp _dynamicRoute = RegExp(r'^/(product|course|my-course|order)/\d+$');

  /// /super-course/<id یا نامِ انگلیسی>
  static final RegExp _superCourseRoute = RegExp(r'^/super-course/[A-Za-z0-9_-]+$');

  /// اگر لینک قابل هندل باشد روت داخلی را برمی‌گرداند، وگرنه null
  static String? resolve(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    String path;

    if (scheme == URLs.appScheme) {
      // persianball://product/12  →  host=product ، path=/12
      path = uri.host.isEmpty
          ? (uri.path.isEmpty ? '/' : uri.path)
          : '/${uri.host}${uri.path}';
    } else if (scheme == 'http' || scheme == 'https') {
      // فقط هاست‌های خودمان؛ پورت اهمیتی ندارد
      if (!URLs.isDeepLinkHost(uri.host)) return null;
      path = uri.path.isEmpty ? '/' : uri.path;
    } else {
      return null;
    }

    return resolvePath(path);
  }

  /// مسیرِ خام (مثلاً از دیتای پوش: '/order/2097') → روت داخلی، یا null اگر
  /// جزو روت‌های اپ نباشد. اسلشِ اول و آخر اختیاری است.
  static String? resolvePath(String raw) {
    var path = raw.trim();
    if (path.isEmpty) return null;
    if (!path.startsWith('/')) path = '/$path';
    // حذف اسلش انتهایی: /product/12/ → /product/12
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    if (_dynamicRoute.hasMatch(path)) return path;
    if (_superCourseRoute.hasMatch(path)) return path;
    if (_staticRoutes.contains(path)) return path;

    return null;
  }
}
