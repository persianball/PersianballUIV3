// lib/core/main_tabs.dart
//
// آدرسِ تب‌های اصلی. تب‌ها صفحه‌ی جدا push نمی‌کنند: همه در یک پوسته
// (PageSwitcher) زنده می‌مانند و با تعویضِ تب فقط آدرسِ مرورگر عوض می‌شود،
// پس نه صفحه‌ای دوباره ساخته می‌شود و نه درخواستی تکرار.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:persian_ball/views/screens/page_switcher.dart';

class MainTabs {
  MainTabs._();

  static const int home = 0;
  static const int courses = 1;
  static const int store = 2;
  static const int profile = 3;

  /// به ترتیبِ تب‌ها
  static const List<String> paths = ['/home', '/courses', '/store', '/profile'];

  /// شماره‌ی تبِ یک آدرس، یا null اگر آدرسِ تب نباشد.
  static int? indexOf(String path) {
    if (path == '/') return home;
    final clean =
        path.endsWith('/') ? path.substring(0, path.length - 1) : path;
    final i = paths.indexOf(clean);
    return i < 0 ? null : i;
  }

  /// فقط نوارِ آدرس را عوض می‌کند؛ هیچ روتی ساخته نمی‌شود.
  static void reportUrl(int tab) =>
      SystemNavigator.routeInformationUpdated(uri: Uri.parse(paths[tab]));

  /// اگر [path] آدرسِ یک تب است و پوسته باز است، به همان پوسته برمی‌گردد و
  /// تب را عوض می‌کند. false یعنی باید مثل بقیه‌ی آدرس‌ها push شود.
  static bool open(NavigatorState navigator, String path) {
    final tab = indexOf(path);
    if (tab == null) return false;
    final shell = MainTabsRoute._alive
        .where((r) => r.navigator == navigator && r.isActive)
        .lastOrNull;
    if (shell == null) return false;
    shell.tab.value = tab;
    // شاید تب همان باشد ولی آدرس را کاربر دستی عوض کرده باشد
    reportUrl(tab);
    navigator.popUntil((r) => r == shell);
    return true;
  }
}

/// روتِ پوسته‌ی تب‌ها. نامش همیشه آدرسِ تبِ فعلی است؛ برای همین وقتی کاربر
/// از صفحه‌ی یک دوره برمی‌گردد، ناوبر خودش دوباره /courses را می‌نویسد.
class MainTabsRoute extends MaterialPageRoute<dynamic> {
  factory MainTabsRoute({RouteSettings? settings}) {
    final tab =
        ValueNotifier<int>(MainTabs.indexOf(settings?.name ?? '/') ?? 0);
    return MainTabsRoute._(tab, settings);
  }

  MainTabsRoute._(this.tab, RouteSettings? settings)
      : super(builder: (_) => PageSwitcher(tab: tab), settings: settings);

  static final List<MainTabsRoute> _alive = [];

  final ValueNotifier<int> tab;

  @override
  RouteSettings get settings {
    final given = super.settings;
    if (tab.value == MainTabs.home && given.name == '/') return given;
    return RouteSettings(
        name: MainTabs.paths[tab.value], arguments: given.arguments);
  }

  @override
  void install() {
    super.install();
    _alive.add(this);
  }

  @override
  void dispose() {
    _alive.remove(this);
    super.dispose();
  }
}
