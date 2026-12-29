// lib/core/slider_link.dart
//
// مقصدِ ضربه روی اسلایدها:
//   • اسلایدِ دوره/کلاس/محصول → صفحه‌ی همان آیتم با `unique_id`
//   • اسلایدِ url (و بقیه) → `click_url`
//   • اگر لینک به سایت/هاست‌های خودِ اپ اشاره کند → ناوبری داخلی
//     (مثلاً https://persianball.ir/course/21 → روت /course/21)
//   • در غیر این صورت → باز شدن در مرورگرِ داخلِ اپ (در وب: تبِ تازه)
import 'package:flutter/material.dart';
import 'package:persian_ball/core/main_tabs.dart';
import 'package:persian_ball/models/slider_item.dart';
import 'package:url_launcher/url_launcher.dart';

class SliderLink {
  SliderLink._();

  /// هاست‌هایی که لینکشان «ارجاع به آیتمی داخل اپ» تلقی می‌شود.
  static const Set<String> _inAppHosts = {
    'persianball.ir',
    'www.persianball.ir',
    'api2.persianball.ir',
    'pball.ah8ad3.ir',
    '2.144.27.195',
  };

  /// نسخه‌ی وبِ خودِ اپ؛ صفحه‌اش بعد از `#` می‌آید.
  static const String _webAppHost = 'persianball.github.io';

  static bool hasTarget(SliderItem item) =>
      routeOf(item) != null || (item.clickUrl?.trim().isNotEmpty ?? false);

  /// صفحه‌ی داخلیِ مقصد، یا null اگر مقصد بیرونِ اپ است یا اصلاً نیست.
  static String? routeOf(SliderItem item) {
    final uri = Uri.tryParse((item.clickUrl ?? '').trim());
    final page = switch (item.kind) {
      SliderKind.course => 'course',
      SliderKind.product => 'product',
      _ => null,
    };
    if (page != null) {
      final id = item.uniqueId ?? _idIn(uri, page);
      if (id != null) return '/$page/$id';
    }
    return uri == null || uri.host.isEmpty ? null : _inAppRoute(uri);
  }

  /// شناسه از لینک، وقتی بک‌اند `unique_id` نداده: `/course/4`،
  /// `#/course/4` یا `/shop/course?id=4`.
  static int? _idIn(Uri? uri, String page) {
    if (uri == null) return null;
    final m = RegExp('/$page/(\\d+)/?\$');
    final found = m.firstMatch(uri.fragment) ?? m.firstMatch(uri.path);
    if (found != null) return int.parse(found.group(1)!);
    return uri.path.endsWith('/$page')
        ? int.tryParse(uri.queryParameters['id'] ?? '')
        : null;
  }

  /// اجرای مقصدِ اسلاید. اگر مقصدی نداشته باشد کاری نمی‌کند.
  static Future<void> open(BuildContext context, SliderItem item) async {
    final route = routeOf(item);
    if (route != null) {
      final navigator = Navigator.of(context);
      if (!MainTabs.open(navigator, route)) navigator.pushNamed(route);
      return;
    }

    final uri = Uri.tryParse((item.clickUrl ?? '').trim());
    if (uri == null || uri.toString().isEmpty) return;
    // بدونِ canLaunchUrl: روی اندروید بدونِ <queries> همیشه false می‌دهد، و
    // مکثِ پیش از باز کردن را مرورگرِ iOS پنجره‌ی مزاحم می‌شمارد.
    try {
      // کاربر در اپ می‌ماند؛ tel: و mailto: را باید خودِ دستگاه باز کند
      await launchUrl(uri,
          mode: uri.isScheme('http') || uri.isScheme('https')
              ? LaunchMode.inAppBrowserView
              : LaunchMode.externalApplication);
    } catch (_) {
      // لینکِ خراب نباید اپ را به خطا بیندازد
    }
  }

  /// اگر لینک به یک آیتمِ قابل‌ناوبری داخل اپ اشاره کند، روت داخلی را
  /// برمی‌گرداند؛ وگرنه null (یعنی باید در مرورگر باز شود).
  static String? _inAppRoute(Uri uri) {
    final host = uri.host.toLowerCase();
    final webApp = host == _webAppHost && uri.fragment.startsWith('/');
    if (!webApp && !_inAppHosts.contains(host)) return null;

    var path = webApp ? uri.fragment : uri.path;
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    final item = RegExp(r'^/(product|course)/(\d+)$').firstMatch(path);
    if (item != null) return '/${item.group(1)}/${item.group(2)}';

    switch (path) {
      case '/products':
      case '/product':
      case '/shop':
        return '/catalog';
      case '':
      case '/':
      case '/home':
        return '/home';
      case '/courses':
      case '/store':
        return path;
    }
    // هاستِ خودی ولی مسیرِ ناشناخته → بگذار در مرورگر باز شود.
    return null;
  }
}
