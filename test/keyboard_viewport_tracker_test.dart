import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/core/web_safe_area/keyboard_viewport_tracker.dart';

void main() {
  test('فقط لحظه‌ی بسته‌شدنِ صفحه‌کلید true می‌دهد', () {
    final k = KeyboardViewportTracker();
    expect(k.update(390, 700), isFalse);
    expect(k.update(390, 500), isFalse); // در حالِ باز شدن
    expect(k.update(390, 400), isFalse);
    expect(k.isOpen, isTrue);
    expect(k.update(390, 644), isTrue); // بسته شد و نوارِ آدرس برگشت
    expect(k.update(390, 700), isFalse);
  });

  test('جمع و باز شدنِ نوارِ آدرس صفحه‌کلید نیست', () {
    final k = KeyboardViewportTracker();
    k.update(390, 700);
    expect(k.update(390, 644), isFalse);
    expect(k.isOpen, isFalse);
    expect(k.update(390, 700), isFalse);
  });

  test('چرخشِ گوشی صفحه‌کلید نیست', () {
    final k = KeyboardViewportTracker();
    k.update(390, 700);
    expect(k.update(844, 340), isFalse);
    expect(k.isOpen, isFalse);
    expect(k.update(390, 700), isFalse);
  });
}
