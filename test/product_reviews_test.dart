import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/models/ProductModel.dart';
import 'package:persian_ball/views/screens/reviews_page.dart';
import 'package:persian_ball/views/widgets/product_review_widgets.dart';
import 'package:persian_ball/views/widgets/product_reviews_section.dart';

List<ProductComment> _comments(int n) => [
      for (int i = 0; i < n; i++)
        ProductComment.fromJson({
          'text': 'نظر $i',
          'created_at': '2026-01-01',
          'username': 'u$i',
        }),
    ];

Future<void> _section(WidgetTester t,
    {List<ProductComment> comments = const [],
    Map<int, int> dist = const {}}) async {
  t.view.physicalSize = const Size(800, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: ProductReviewsSection(
          productId: 1,
          avgRate: 5, // پیش‌فرضِ بک‌اند برای محصولِ بی‌رأی
          ratingDistribution: dist,
          comments: comments,
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('بدونِ امتیاز خط تیره می‌آید، نه ۵', (t) async {
    await _section(t, dist: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0});
    expect(find.text('–'), findsOneWidget);
    expect(find.text('5.0'), findsNothing);
    expect(find.text('بدون امتیاز'), findsOneWidget);
  });

  testWidgets('با امتیاز، میانگین نشان داده می‌شود', (t) async {
    await _section(t, dist: {5: 2});
    expect(find.text('5.0'), findsOneWidget);
    expect(find.text('–'), findsNothing);
  });

  testWidgets('تا سه نظر دکمه‌ی «همه» ندارد', (t) async {
    await _section(t, comments: _comments(3));
    expect(find.byType(ProductCommentTile), findsNWidgets(3));
    expect(find.textContaining('مشاهده‌ی همه'), findsNothing);
  });

  testWidgets('بیشتر از سه نظر → صفحه‌ی جدا با ردیف‌های تنبل', (t) async {
    await _section(t, comments: _comments(60));
    expect(find.byType(ProductCommentTile), findsNWidgets(3));
    await t.tap(find.text('مشاهده‌ی همه‌ی 60 نظر'));
    await t.pumpAndSettle();
    expect(find.byType(ReviewsPage), findsOneWidget);
    expect(find.text('نظر 0'), findsOneWidget);
    expect(find.text('نظر 59'), findsNothing);
    expect(t.widgetList(find.byType(ProductCommentTile)).length, lessThan(30));
    await t.scrollUntilVisible(find.text('نظر 59'), 600,
        scrollable: find.descendant(
            of: find.byType(ReviewsPage), matching: find.byType(Scrollable)));
    expect(find.text('نظر 59'), findsOneWidget);
  });

  test('تازه‌ترین نظر اول است و امتیازِ نظر اگر بیاید خوانده می‌شود', () {
    final d = ProductDetail.fromJson({
      'id': 1,
      'category': {'id': 1, 'name_farsi': 'x'},
      'comments': [
        {'text': 'قدیمی', 'created_at': '2024-01-01'},
        {'text': 'تازه', 'created_at': '2026-01-01', 'rating': 4},
      ],
    });
    expect(d.comments.map((c) => c.text), ['تازه', 'قدیمی']);
    expect(d.comments.map((c) => c.rating), [4, null]);
  });
}
