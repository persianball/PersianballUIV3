// lib/utils/video_thumbnail.dart

/// آدرس‌های احتمالیِ کاورِ یک ویدیوی آروان، به ترتیبِ امتحان.
///
/// بک‌اند برای ویدیوی واریانت کاور نمی‌فرستد، ولی آروان کنارِ هر ویدیو یک
/// `thumbnail` می‌گذارد؛ ویدیوهای قدیمی jpg و جدیدها png دارند. لینکِ غیرِ
/// آروان → لیستِ خالی.
List<String> videoThumbnailCandidates(String? videoUrl) {
  final uri = Uri.tryParse((videoUrl ?? '').trim());
  if (uri == null || !uri.host.endsWith('.arvanvod.ir')) return const [];
  final parts = uri.pathSegments;
  if (parts.length < 3) return const [];
  final base = '${uri.scheme}://${uri.host}/${parts[0]}/${parts[1]}';
  return ['$base/thumbnail.jpg', '$base/thumbnail.png'];
}
