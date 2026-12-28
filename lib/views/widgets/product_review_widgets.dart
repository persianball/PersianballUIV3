// lib/views/widgets/product_review_widgets.dart
//
// تکه‌های مشترکِ نظرها بینِ صفحه‌ی محصول و صفحه‌ی «همه‌ی نظرها».
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/constant/app_text_styles.dart';
import 'package:persian_ball/models/ProductModel.dart';

/// خلاصه‌ی امتیاز: میانگین، تعداد رأی و تفکیک ستاره‌ای.
///
/// داده‌ی نمودار از `rating_distribution` بک‌اند می‌آید. پیش‌تر چنین فیلدی
/// نبود و نمودار همه‌ی نظرها را زیر ستاره‌ی گردشده‌ی میانگین می‌ریخت که
/// ساختگی بود؛ حالا واقعی است. امتیاز و نظر همچنان دو چیز جدا هستند —
/// یک نظر می‌تواند امتیاز نداشته باشد و برعکس.
class ProductRatingSummary extends StatelessWidget {
  const ProductRatingSummary({
    super.key,
    required this.avgRate,
    required this.ratingDistribution,
  });

  final double avgRate;

  /// ستاره → تعداد
  final Map<int, int> ratingDistribution;

  @override
  Widget build(BuildContext context) {
    final dist = ratingDistribution;
    final totalVotes = dist.values.fold<int>(0, (a, b) => a + b);

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: ShapeDecoration(
          color: AppColor.card,
          shape: AppShapes.border(
            AppShapes.rLg,
            side: const BorderSide(color: AppColor.line),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  // بک‌اند برای محصولِ بی‌رأی هم avg_rate را ۵ می‌فرستد
                  totalVotes > 0 ? avgRate.toStringAsFixed(1) : '–',
                  style: const TextStyle(
                    fontFamily: 'Estedad',
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: AppColor.ink,
                  ),
                ),
                const SizedBox(height: 2),
                RatingStars(totalVotes > 0 ? avgRate.round() : 0, size: 13),
                const SizedBox(height: 4),
                Text(
                  totalVotes > 0 ? '$totalVotes امتیاز' : 'بدون امتیاز',
                  style: AppTextStyles.labelSm,
                ),
              ],
            ),
            const SizedBox(width: 14),
            Container(width: 1, height: 64, color: AppColor.line),
            const SizedBox(width: 14),
            // نمودار تفکیک: از ۵ ستاره به ۱
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int star = 5; star >= 1; star--)
                    _distributionRow(star, dist[star] ?? 0, totalVotes),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _distributionRow(int star, int count, int total) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: 10,
            child: Text('$star',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Estedad',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColor.inkMuted)),
          ),
          const SizedBox(width: 3),
          const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: ratio),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  color: AppColor.pitchGreen,
                  backgroundColor: AppColor.cardMuted,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 20,
            child: Text('$count',
                textAlign: TextAlign.left,
                style: AppTextStyles.labelSm),
          ),
        ],
      ),
    );
  }
}

/// پنج ستاره که [rating] تای اولش پر است.
class RatingStars extends StatelessWidget {
  const RatingStars(this.rating, {super.key, this.size = 16});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (i) => Icon(
            i < rating ? Icons.star_rounded : Icons.star_border_rounded,
            size: size,
            color: i < rating ? Colors.amber : AppColor.lineStrong,
          ),
        ),
      );
}

/// نظر واقعی محصول (مدل ProductComment از پاسخ بک‌اند).
///
/// نامِ کاربر با آواتارِ حرف‌اول و رنگِ اختصاصی نمایش داده می‌شود؛
/// ستاره‌ها فقط وقتی می‌آیند که بک‌اند امتیاز را همراهِ نظر بفرستد.
class ProductCommentTile extends StatelessWidget {
  const ProductCommentTile({super.key, required this.comment});

  final ProductComment comment;

  /// رنگِ آواتار از روی نام ساخته می‌شود تا هر کاربر همیشه یک رنگ ثابت
  /// داشته باشد (بدون نیاز به فیلدِ رنگ از بک‌اند).
  static const List<List<Color>> _avatarPalette = [
    [Color(0xFF2FA45C), Color(0xFF1B7A3E)],
    [Color(0xFF4C8DF6), Color(0xFF2563EB)],
    [Color(0xFF9B6BE0), Color(0xFF7C3AED)],
    [Color(0xFFF0A03C), Color(0xFFD97706)],
    [Color(0xFF20B7B0), Color(0xFF0E8F8A)],
    [Color(0xFFEF6A6A), Color(0xFFDC2626)],
  ];

  List<Color> _avatarColors(String seed) {
    var hash = 0;
    for (final code in seed.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return _avatarPalette[hash % _avatarPalette.length];
  }

  @override
  Widget build(BuildContext context) {
    final c = comment;
    final colors = _avatarColors(c.username.isEmpty ? c.text : c.username);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: ShapeDecoration(
          color: AppColor.card,
          shape: AppShapes.border(
            AppShapes.rLg,
            side: const BorderSide(color: AppColor.line),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: colors,
                    ),
                    shape: const CircleBorder(),
                  ),
                  child: Text(
                    c.initial,
                    style: const TextStyle(
                      fontFamily: 'Estedad',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        c.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Estedad',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColor.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(_shortDate(c.createAt), style: AppTextStyles.labelSm),
                    ],
                  ),
                ),
                if (c.rating case final rating?) RatingStars(rating, size: 14),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              c.text,
              style: const TextStyle(
                fontFamily: 'Estedad',
                fontSize: 13,
                height: 1.85,
                color: AppColor.ink,
              ),
            ),
            if (c.adminResponse.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: ShapeDecoration(
                  color: AppColor.pitchGreenSoft,
                  shape: AppShapes.border(AppShapes.rMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.storefront_rounded,
                            size: 14, color: AppColor.pitchGreen),
                        const SizedBox(width: 5),
                        Text('پاسخ فروشگاه',
                            style: AppTextStyles.labelSm.copyWith(
                                color: AppColor.pitchGreen,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      c.adminResponse,
                      style: const TextStyle(
                        fontFamily: 'Estedad',
                        fontSize: 12,
                        height: 1.8,
                        color: AppColor.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// تاریخ ISO بک‌اند فقط تا روز نمایش داده می‌شود
  String _shortDate(String raw) =>
      raw.length >= 10 ? raw.substring(0, 10) : raw;
}
