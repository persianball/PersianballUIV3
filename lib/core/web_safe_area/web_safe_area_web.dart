import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:persian_ball/core/web_safe_area/keyboard_viewport_tracker.dart';
import 'package:web/web.dart' as web;

/// فاصله‌ی امنِ فعلیِ مرورگر به پیکسلِ منطقی.
final ValueNotifier<EdgeInsets> webSafeArea =
    ValueNotifier<EdgeInsets>(EdgeInsets.zero);

web.HTMLElement? _probe;

/// یک عنصرِ نامرئی با paddingِ برابرِ env(safe-area-inset-*) می‌سازد و با هر
/// تغییرِ اندازه یا چرخش دوباره می‌خواندش. هیچ‌وقت throw نمی‌کند.
void initWebSafeArea() {
  if (_probe != null) return;
  try {
    final el = web.document.createElement('div') as web.HTMLElement;
    el.style.cssText = 'position:fixed;top:0;left:0;width:0;height:0;'
        'visibility:hidden;pointer-events:none;'
        'padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) '
        'env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px);';
    web.document.documentElement?.appendChild(el);
    _probe = el;
    _read();
    final listener = ((web.Event _) => _read()).toJS;
    web.window.addEventListener('resize', listener);
    web.window.addEventListener('orientationchange', listener);
    web.window.visualViewport?.addEventListener('resize', listener);
    _healAfterKeyboard();
    // کروم مقدار را کمی بعد از اولین چیدمان نهایی می‌کند.
    Future<void>.delayed(const Duration(milliseconds: 600), _read);
  } catch (_) {
    // بدونِ فاصله‌ی امن هم اپ باید بالا بیاید
  }
}

final KeyboardViewportTracker _keyboard = KeyboardViewportTracker();

/// بعد از بسته‌شدنِ صفحه‌کلید، اندازه‌ی صفحه را دوباره به فلاتر می‌دهد.
///
/// موتورِ وب تا وقتی فیلدی در حالِ ویرایش است ارتفاعِ صفحه را ثابت نگه
/// می‌دارد و فقط با رویدادِ resize دوباره می‌سنجد. اگر صفحه‌کلید با دکمه‌ی
/// برگشت بسته شود یا فیلد بعد از آخرین resize رها شود، دیگر رویدادی نمی‌آید و
/// صفحه با اندازه‌ی کهنه می‌ماند: یا جای صفحه‌کلید خالی می‌ماند، یا پایینِ
/// صفحه (دکمه‌ی سبد) از دید بیرون می‌افتد.
void _healAfterKeyboard() {
  final viewport = web.window.visualViewport;
  if (viewport == null) return;
  // فقط دستگاهِ لمسی؛ روی دسکتاپ کوچک‌کردنِ پنجره صفحه‌کلید نیست.
  if (!web.window.matchMedia('(pointer: coarse)').matches) return;

  // فقط اگر در این فاصله فیلدِ دیگری باز نشده باشد
  void remeasure() {
    if (_isTextField(web.document.activeElement)) return;
    web.window.scrollTo(0.toJS, 0);
    viewport.dispatchEvent(web.Event('resize'));
  }

  viewport.addEventListener(
      'resize',
      ((web.Event _) {
        if (!_keyboard.update(viewport.width, viewport.height)) return;
        // صفحه‌کلید بسته شد ولی فیلد هنوز فوکوس دارد (دکمه‌ی برگشتِ اندروید)
        final active = web.document.activeElement;
        if (_isTextField(active)) (active as web.HTMLElement).blur();
      }).toJS);
  _keyboard.update(viewport.width, viewport.height);

  web.document.addEventListener(
      'focusout',
      ((web.Event _) {
        // بسته‌شدنِ صفحه‌کلید انیمیشن دارد و مدتش در هر گوشی فرق می‌کند
        for (final ms in const [80, 350, 800]) {
          Future<void>.delayed(Duration(milliseconds: ms), remeasure);
        }
      }).toJS);
}

/// فیلدِ متنیِ فلاتر داخلِ shadow root نیست و همان activeElement است.
bool _isTextField(web.Element? el) {
  final tag = el?.tagName.toUpperCase();
  return tag == 'INPUT' || tag == 'TEXTAREA';
}

double _px(String v) => double.tryParse(v.replaceAll('px', '').trim()) ?? 0;

void _read() {
  final el = _probe;
  if (el == null) return;
  try {
    final s = web.window.getComputedStyle(el);
    final next = EdgeInsets.fromLTRB(
      _px(s.paddingLeft),
      _px(s.paddingTop),
      _px(s.paddingRight),
      _px(s.paddingBottom),
    );
    if (next != webSafeArea.value) webSafeArea.value = next;
  } catch (_) {}
}
