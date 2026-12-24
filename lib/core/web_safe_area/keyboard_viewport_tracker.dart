// lib/core/web_safe_area/keyboard_viewport_tracker.dart

/// از روی ارتفاعِ دیدنیِ مرورگر می‌فهمد صفحه‌کلیدِ گوشی کِی بسته شده.
///
/// مرورگر رویدادی برای بسته‌شدنِ صفحه‌کلید ندارد. اینجا بزرگ‌ترین ارتفاعِ
/// دیده‌شده در هر عرض «ارتفاعِ کامل» حساب می‌شود؛ کم‌شدنِ زیاد یعنی صفحه‌کلید
/// باز شده و برگشتن به نزدیکِ همان یعنی بسته شده. نوارِ آدرس (~۵۶px) چون از
/// آستانه کوچک‌تر است صفحه‌کلید حساب نمی‌شود.
class KeyboardViewportTracker {
  static const double _threshold = 140;

  double _width = 0;
  double _fullHeight = 0;
  bool _open = false;

  bool get isOpen => _open;

  /// اندازه‌ی تازه را ثبت می‌کند؛ true فقط همان لحظه‌ای که صفحه‌کلید بسته شد.
  bool update(double width, double height) {
    if ((width - _width).abs() > 1) {
      // چرخشِ گوشی: ارتفاعِ کاملِ قبلی دیگر معنا ندارد
      _width = width;
      _fullHeight = height;
      _open = false;
      return false;
    }
    if (height > _fullHeight) _fullHeight = height;
    final bool open = _fullHeight - height > _threshold;
    final bool justClosed = _open && !open;
    _open = open;
    return justClosed;
  }
}
