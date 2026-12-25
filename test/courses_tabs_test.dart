import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/services/course_service.dart';
import 'package:persian_ball/views/screens/courses_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('تبِ کلاس‌ها فقط با showClasses هست و دو تبِ دیگر کار می‌کنند',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final asked = <Uri>[];
    await http.runWithClient(() async {
      await t.pumpWidget(const MaterialApp(home: CoursesPage()));
      await t.pump(const Duration(seconds: 1));

      const shown = CoursesPage.showClasses;
      expect(find.text('کلاس‌ها'), shown ? findsOneWidget : findsNothing);
      expect(find.byType(Tab), findsNWidgets(shown ? 3 : 2));
      expect(
          asked.any((u) =>
              u.path.endsWith('/product/course/') &&
              u.queryParameters['category'] ==
              '${CourseService.classCategory}'),
          shown);

      await t.tap(find.text('دوره‌های من'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final tabs = t.widget<TabBarView>(find.byType(TabBarView)).controller!;
      expect(tabs.index, tabs.length - 1);
      expect(t.takeException(), isNull);
    }, () => MockClient((r) async {
          asked.add(r.url);
          return http.Response(
              '{"count":0,"next":null,"previous":null,"results":[]}', 200);
        }));
  });
}
