import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/models/super_course.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';
import 'package:persian_ball/views/widgets/super_course_strip.dart';

void main() {
  testWidgets('کاورِ مسیر بریده نمی‌شود', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SuperCourseStrip(items: [
          SuperCourse.fromJson(
              {'id': 1, 'title': 'مسیر', 'cover': '/media/a.png'}),
        ]),
      ),
    ));
    expect(find.byType(FullPicture), findsOneWidget);
    final frame = t.getSize(find.byType(FullPicture));
    expect(frame.width, frame.height, reason: 'عکس‌ها ۱:۱ هستند');
    expect(t.takeException(), isNull);
    expect(t.widget<AppNetworkImage>(find.byType(AppNetworkImage)).fit,
        BoxFit.contain);
  });

  testWidgets('بدونِ عکس، تصویرِ پیش‌فرض کلِ کادر را پر می‌کند', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: SizedBox(height: 180, child: FullPicture(url: '')),
    ));
    expect(t.widget<Image>(find.byType(Image)).fit, BoxFit.cover);
  });

  testWidgets('جای‌گزینِ دلخواه به‌جای تصویرِ پیش‌فرض می‌آید', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: FullPicture(url: '', fallback: Icon(Icons.school_rounded)),
    ));
    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
