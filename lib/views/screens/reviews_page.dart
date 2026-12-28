// lib/views/screens/reviews_page.dart
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_breakpoints.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/models/ProductModel.dart';
import 'package:persian_ball/views/widgets/product_review_widgets.dart';

/// همه‌ی نظرهای یک محصول؛ وقتی تعدادشان از پیش‌نمایشِ صفحه‌ی محصول بیشتر است.
///
/// بک‌اند همه‌ی نظرها را یک‌جا همراهِ محصول می‌دهد و صفحه‌بندی ندارد، پس
/// اینجا درخواستِ تازه‌ای نمی‌رود؛ فقط ردیف‌های داخلِ دید ساخته می‌شوند.
class ReviewsPage extends StatelessWidget {
  const ReviewsPage({
    super.key,
    required this.avgRate,
    required this.ratingDistribution,
    required this.comments,
  });

  final double avgRate;
  final Map<int, int> ratingDistribution;
  final List<ProductComment> comments;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColor.milk,
        appBar: AppBar(
          backgroundColor: AppColor.milk,
          foregroundColor: AppColor.ink,
          elevation: 0,
          title: Text('نظرات کاربران (${comments.length})',
              style: const TextStyle(
                  fontFamily: 'Estedad', fontSize: 16, color: AppColor.ink)),
        ),
        body: SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: comments.length + 1,
            itemBuilder: (_, i) => CenteredContent(
              maxWidth: 800,
              child: i == 0
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ProductRatingSummary(
                        avgRate: avgRate,
                        ratingDistribution: ratingDistribution,
                      ),
                    )
                  : ProductCommentTile(comment: comments[i - 1]),
            ),
          ),
        ),
      ),
    );
  }
}
