import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/constant/apparel_size_chart.dart';
import 'package:persian_ball/constant/shoe_size_chart.dart';
import 'package:persian_ball/views/widgets/apparel_size_guide.dart';

void main() {
  test('کفش و لباس راهنمای جدا دارند و توپ هیچ‌کدام', () {
    bool shoe(String c, String n, List<String> s) => ShoeSizeChart.appliesTo(
        categoryName: c, productName: n, sizes: s);
    bool apparel(String c, String n, List<String> s) =>
        ApparelSizeChart.appliesTo(categoryName: c, productName: n, sizes: s);

    expect(apparel('لباس', 'تی شرت', ['M', 'xxl']), isTrue);
    expect(shoe('لباس', 'تی شرت', ['M', 'xxl']), isFalse);
    expect(apparel('کفش', 'کفش فلو', ['40']), isFalse);
    expect(apparel('توپ', 'توپ فریستایل', ['5']), isFalse);
    expect(shoe('توپ', 'توپ فریستایل', ['5']), isFalse);
  });

  test('ردیف‌های جدول پشتِ سرِ هم‌اند و جای خالی ندارند', () {
    final rows = ApparelSizeChart.rows;
    for (int i = 1; i < rows.length; i++) {
      expect(rows[i].chestMin, rows[i - 1].chestMax + 1);
    }
    expect(ApparelSizeChart.forChest(98)!.size, 'M');
    expect(ApparelSizeChart.forChest(200), isNull);
  });

  testWidgets('متنِ لباس دارد و با همان نوشته‌ی سرور انتخاب می‌کند', (t) async {
    t.view.physicalSize = const Size(420, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    String? picked;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ApparelSizeGuide(
          availability: const {'M': true, 'XXL': true, 'L': false},
          selectedSize: 'M',
          onPick: (s) => picked = s,
        ),
      ),
    ));
    expect(find.text('راهنمای سایزِ لباس'), findsOneWidget);
    expect(find.textContaining('پاشنه'), findsNothing);
    expect(find.text('انتخاب شده'), findsOneWidget);

    await t.tap(find.text('۱۰۳ تا ۱۱۱'));
    await t.pumpAndSettle();
    expect(find.text('در این مدل فعلاً ناموجود است'), findsOneWidget);

    await t.tap(find.text('۱۲۲ تا ۱۳۲'));
    await t.pumpAndSettle();
    await t.tap(find.text('انتخابِ سایزِ 2XL'));
    await t.pumpAndSettle();
    expect(picked, 'XXL');
  });
}
