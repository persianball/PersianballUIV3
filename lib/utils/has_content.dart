// lib/utils/has_content.dart

final RegExp _media =
    RegExp(r'<\s*(img|video|iframe|oembed)\b', caseSensitive: false);
final RegExp _tag = RegExp(r'<[^>]*>');
final RegExp _blank =
    RegExp(r'(&nbsp;|&zwnj;|[\s\u00A0\u200B-\u200F\uFEFF])+');

/// متن یا HTMLِ پنلِ ادمین واقعاً چیزی برای نشان دادن دارد؟
///
/// null، رشته‌ی خالی، «null» و HTMLِ بی‌محتوا (مثل `<p>&nbsp;</p>` که
/// ویرایشگر برای فیلدِ خالی ذخیره می‌کند) یعنی نه. HTMLی که فقط تصویر یا
/// ویدیو دارد محتوا حساب می‌شود.
bool hasContent(String? raw) {
  if (raw == null) return false;
  if (_media.hasMatch(raw)) return true;
  final text = raw.replaceAll(_tag, '').replaceAll(_blank, '');
  return text.isNotEmpty && text.toLowerCase() != 'null';
}
