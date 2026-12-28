// lib/views/widgets/product_reviews_section.dart
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_text_styles.dart';
import 'package:persian_ball/models/ProductModel.dart';
import 'package:persian_ball/services/rating_service.dart';
import 'package:persian_ball/views/screens/reviews_page.dart';
import 'package:persian_ball/views/widgets/app_buttons.dart';
import 'package:persian_ball/views/widgets/product_review_widgets.dart';

/// بخش نظرات و پرسش‌وپاسخ محصول در صفحه جزئیات کالا
class ProductReviewsSection extends StatefulWidget {
  final int productId;

  /// میانگین امتیاز واقعی محصول (فیلد avg_rate در پاسخ محصول)
  final double avgRate;

  /// تفکیک ستاره‌ای واقعی (فیلد rating_distribution): ستاره → تعداد
  final Map<int, int> ratingDistribution;

  /// نظرهای *تأییدشده*ی محصول (فیلد comments در پاسخ محصول).
  /// بک‌اند endpoint جداگانه‌ای برای خواندن نظرها ندارد.
  final List<ProductComment> comments;

  /// بعد از ثبت نظر/امتیاز، صفحه‌ی محصول دوباره از سرور خوانده می‌شود
  final VoidCallback? onSubmitted;

  const ProductReviewsSection({
    super.key,
    required this.productId,
    this.avgRate = 0,
    this.ratingDistribution = const {},
    this.comments = const [],
    this.onSubmitted,
  });

  @override
  State<ProductReviewsSection> createState() => _ProductReviewsSectionState();
}

class _ProductReviewsSectionState extends State<ProductReviewsSection> {
  /// بیشتر از این، بقیه‌ی نظرها در [ReviewsPage] دیده می‌شوند
  static const int _previewCount = 3;

  bool _submitting = false;

  void _openAllReviews() => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReviewsPage(
            avgRate: widget.avgRate,
            ratingDistribution: widget.ratingDistribution,
            comments: widget.comments,
          ),
        ),
      );

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontFamily: 'Estedad')),
        backgroundColor: error ? AppColor.danger : AppColor.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('نظرات کاربران', 'ثبت نظر', _openReviewSheet),
            ProductRatingSummary(
              avgRate: widget.avgRate,
              ratingDistribution: widget.ratingDistribution,
            ),
            const SizedBox(height: 4),
            if (widget.comments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('هنوز نظری برای این کالا ثبت نشده است',
                    style: AppTextStyles.labelSm),
              )
            else ...[
              for (final c in widget.comments.take(_previewCount))
                ProductCommentTile(comment: c),
              if (widget.comments.length > _previewCount)
                SoftButton(
                  label: 'مشاهده‌ی همه‌ی ${widget.comments.length} نظر',
                  height: 44,
                  onPressed: _openAllReviews,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String action, VoidCallback onTap) => Row(
        children: [
          Expanded(
            child: Text(title,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headlineMd.copyWith(fontSize: 16)),
          ),
          const SizedBox(width: 8),
          // TextButton ساده از متنِ کنارش قابل تشخیص نبود و کاربر نمی‌فهمید
          // قابلِ زدن است؛ حالا دکمه‌ی قرصیِ گرادیانی با آیکن است.
          GradientButton(
            label: action,
            icon: const Icon(Icons.rate_review_outlined),
            onPressed: onTap,
            expand: false,
            height: 38,
            fontSize: 12.5,
          ),
        ],
      );

  /// امتیاز و متن نظر را به APIهای واقعی v2/rating می‌فرستد.
  ///
  /// این دو، دو اندپوینت جدا هستند: اگر ثبت امتیاز شکست بخورد، متن نظر
  /// همچنان ارسال می‌شود و برعکس؛ نتیجه‌ی هرکدام جدا به کاربر گفته می‌شود.
  /// ثبت نظر و امتیاز. هر دو اختیاری‌اند: کاربر می‌تواند فقط متن بنویسد
  /// (بدون امتیاز)، فقط ستاره بدهد، یا هر دو را با هم بفرستد.
  Future<void> _submitReview({int? rating, String? text}) async {
    final body = (text ?? '').trim();
    final bool hasText = body.isNotEmpty;
    final bool hasRating = rating != null && rating > 0;
    if (!hasText && !hasRating) return;

    setState(() => _submitting = true);

    RatingResult? commentResult;
    RatingResult? rateResult;

    if (hasText) {
      commentResult = await RatingService.commentOnProduct(
        productId: widget.productId,
        text: body,
      );
    }
    // فقط وقتی کاربر واقعاً ستاره‌ای انتخاب کرده باشد امتیاز فرستاده می‌شود؛
    // پیش‌تر امتیاز پیش‌فرض ۵ بود و نظرِ بدون امتیاز هم بی‌اطلاعِ کاربر
    // ۵ ستاره ثبت می‌کرد.
    if (hasRating) {
      rateResult = await RatingService.rateProduct(
        productId: widget.productId,
        rating: rating,
      );
    }

    if (!mounted) return;
    setState(() => _submitting = false);

    if (commentResult != null) {
      _snack(commentResult.message, error: !commentResult.success);
    }
    if (rateResult != null && !rateResult.success) {
      _snack('ثبت امتیاز: ${rateResult.message}', error: true);
    } else if (commentResult == null && rateResult != null) {
      _snack(rateResult.message);
    }

    if ((commentResult?.success ?? false) || (rateResult?.success ?? false)) {
      widget.onSubmitted?.call();
    }
  }

  void _openReviewSheet() {
    // ۰ یعنی «امتیازی انتخاب نشده»
    int rating = 0;
    final bodyCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.obsidianBg,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColor.outlineVariantDark),
        borderRadius: AppShapes.radius(AppShapes.rMd),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (ctx, setSheet) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ثبت نظر', style: AppTextStyles.headlineMd.copyWith(fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('امتیاز (اختیاری)', style: AppTextStyles.labelSm),
                    const Spacer(),
                    if (rating > 0)
                      TextButton(
                        onPressed: () => setSheet(() => rating = 0),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text('حذف امتیاز',
                            style: AppTextStyles.labelSm
                                .copyWith(color: AppColor.danger)),
                      ),
                  ],
                ),
                Row(
                  children: List.generate(
                    5,
                    (i) => IconButton(
                      padding: EdgeInsets.zero,
                      tooltip: '${i + 1} ستاره',
                      // زدنِ دوباره‌ی همان ستاره، امتیاز را برمی‌دارد
                      onPressed: () => setSheet(
                          () => rating = (rating == i + 1) ? 0 : i + 1),
                      icon: Icon(
                        i < rating ? Icons.star : Icons.star_border,
                        color: i < rating ? Colors.amber : AppColor.lineStrong,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 4,
                  onChanged: (_) => setSheet(() {}),
                  style: const TextStyle(
                      fontFamily: 'Estedad', fontSize: 13, color: AppColor.onSurface),
                  decoration: InputDecoration(
                    hintText: 'تجربه خود از این کالا را بنویسید…',
                    hintStyle: const TextStyle(
                        fontFamily: 'Estedad',
                        fontSize: 12,
                        color: AppColor.onSurfaceVariant),
                    filled: true,
                    fillColor: AppColor.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: AppShapes.radius(AppShapes.rMd),
                      borderSide: BorderSide(color: AppColor.outlineVariantDark),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppShapes.radius(AppShapes.rMd),
                      borderSide: BorderSide(color: AppColor.outlineVariantDark),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppShapes.radius(AppShapes.rMd),
                      borderSide: BorderSide(color: AppColor.goldEnd, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                GradientButton(
                  label: 'ثبت نظر',
                  icon: const Icon(Icons.send_rounded),
                  loading: _submitting,
                  // نوشتنِ متن یا دادنِ امتیاز، هرکدام به‌تنهایی کافی است
                  enabled: bodyCtrl.text.trim().isNotEmpty || rating > 0,
                  onPressed: () async {
                    final text = bodyCtrl.text.trim();
                    if (text.isEmpty && rating == 0) return;
                    Navigator.of(ctx).pop();
                    await _submitReview(rating: rating, text: text);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
