// lib/utils/week_name.dart

/// نامِ یک هفته همان‌طور که باید به کاربر نشان داده شود.
///
/// بک‌اند نامِ هفته‌های یک دوره‌ی چنددوره‌ای را به شکلِ
/// «۴-دوره دریبلینگ سرعت – پا عوض کردن – هفته اول» می‌دهد: شماره‌ی ردیف، نامِ
/// دوره، هفته. اینجا فقط **نمایش** جدا می‌شود؛ هیچ گروه یا دوره‌ای از روی نام
/// ساخته نمی‌شود (ساختارِ مسیر ← دوره ← هفته از سوپرکورس می‌آید).
class WeekName {
  const WeekName({required this.full, required this.main, this.week});

  /// نام بدونِ شماره‌ی ردیفِ اولش: «دوره هنر سر توپ - هفته اول»
  final String full;

  /// بخشِ اصلی: «دوره هنر سر توپ»
  final String main;

  /// «هفته اول»، یا null وقتی نام چنین بخشی ندارد
  final String? week;

  static final RegExp _leadingNumber = RegExp(r'^\s*[0-9۰-۹]+\s*[-–—.)]\s*');
  static final RegExp _weekTail = RegExp(r'^(.+?)\s*[-–—]\s*(هفته[^-–—]*)$');

  /// null وقتی هفته نامی ندارد.
  static WeekName? parse(String? raw) {
    final full = (raw ?? '')
        .replaceFirst(_leadingNumber, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (full.isEmpty || full == 'null') return null;
    final m = _weekTail.firstMatch(full);
    if (m == null) return WeekName(full: full, main: full);
    return WeekName(full: full, main: m[1]!.trim(), week: m[2]!.trim());
  }
}
