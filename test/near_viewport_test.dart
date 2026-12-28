import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/views/widgets/near_viewport.dart';

void main() {
  testWidgets('دور از دید ساخته نمی‌شود؛ با اسکرول یا جابه‌جایی ساخته می‌شود',
      (t) async {
    final tick = ValueNotifier(0);
    addTearDown(tick.dispose);
    double gap = 3000;
    late StateSetter rebuild;
    Widget lazy(String name) => NearViewport(
          recheck: tick,
          placeholder: const SizedBox(height: 40),
          child: SizedBox(height: 40, child: Text(name)),
        );
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: StatefulBuilder(builder: (_, set) {
            rebuild = set;
            return Column(children: [
              lazy('بالا'),
              SizedBox(height: gap),
              lazy('وسط'),
              const SizedBox(height: 3000),
              lazy('پایین'),
            ]);
          }),
        ),
      ),
    ));
    await t.pump();
    expect(find.text('بالا'), findsOneWidget);
    expect(find.text('وسط'), findsNothing);

    rebuild(() => gap = 100);
    await t.pump();
    tick.value++;
    await t.pump();
    expect(find.text('وسط'), findsOneWidget);
    expect(find.text('پایین'), findsNothing);

    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -2900));
    await t.pumpAndSettle();
    expect(find.text('پایین'), findsOneWidget);
    // یک‌بار که ساخته شد می‌ماند
    expect(find.text('بالا'), findsOneWidget);
  });

  testWidgets('داخلِ لیستِ shrinkWrap هم با اسکرولِ صفحه ساخته می‌شود',
      (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            const SizedBox(height: 3000),
            ListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                NearViewport(
                  placeholder: SizedBox(height: 40),
                  child: SizedBox(height: 40, child: Text('ردیف')),
                ),
              ],
            ),
          ]),
        ),
      ),
    ));
    await t.pump();
    expect(find.text('ردیف'), findsNothing);
    await t.drag(
        find.byType(SingleChildScrollView), const Offset(0, -2900));
    await t.pumpAndSettle();
    expect(find.text('ردیف'), findsOneWidget);
  });

  testWidgets('با یک پرشِ ناگهانیِ اسکرول هم ساخته می‌شود', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        // مثلِ صفحه‌ی دوره: همه‌ی ردیف‌ها یک فرزندِ بلندِ ListView هستند
        body: ListView(controller: scroll, children: const [
          Column(children: [
            SizedBox(height: 3000),
            NearViewport(
              placeholder: SizedBox(height: 40),
              child: SizedBox(height: 40, child: Text('ردیف')),
            ),
            SizedBox(height: 3000),
          ]),
        ]),
      ),
    ));
    await t.pump();
    expect(find.text('ردیف'), findsNothing);
    // چرخِ ماوس یا کلیدِ End فقط یک خبر می‌دهد، آن هم پیش از چیدمانِ تازه
    scroll.jumpTo(2800);
    await t.pump();
    await t.pump();
    expect(find.text('ردیف'), findsOneWidget);
  });
}
