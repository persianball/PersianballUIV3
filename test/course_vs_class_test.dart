import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';
import 'package:persian_ball/bloc/cart/cart_bloc.dart';
import 'package:persian_ball/models/course_detail_model.dart';
import 'package:persian_ball/utils/week_name.dart';
import 'package:persian_ball/views/screens/course_detail_page.dart';
import 'package:persian_ball/views/screens/super_course_page.dart';

Map<String, dynamic> _course(int id, {required int category}) => {
      'id': id,
      'section_count': 2,
      'week_count': 2,
      'course_title': 'عنوانِ آزمایشی',
      'image': '',
      'course_description': 'توضیح',
      'course_difficulty': 'مقدماتی',
      'course_duration': 0,
      'category': {'id': category, 'name_farsi': 'x', 'image': null},
      'super_courses': [],
      'detail': {
        'pre_requirement': 'ندارد',
        'video_count': 2,
        'length': 0,
        'sections': [
          for (final (n, name) in [
            ('1', '4-دوره دریبلینگ سرعت – پا عوض کردن – هفته اول'),
            ('2', '16-انواع دریبل'),
          ])
            {
              'week_number': n,
              'week_name': name,
              'sections': [
                {'title': 'ویدیو', 'is_locked': false, 'video_url': '', 'video_thumbnail': null}
              ],
            },
        ],
        'time_and_location': [
          {
            'is_active': true,
            'image': null,
            'price': 5000000,
            'location': category == 4 ? 'شرق' : null,
            'time': category == 4 ? 'یک‌شنبه ۱۸:۳۰' : null,
            'coach': category == 4 ? null : {'id': 1, 'full_name': 'پشتیبان عادی', 'avatar': null},
            'course_name': 'عنوان',
            'gift_product': category == 4 ? null : {'id': 1, 'product_name': 'بدون فلش'},
            'id': 10,
            'shipment_required': false,
            'discount_percentage': 0,
            'capacity': 100,
          },
        ],
      },
    };

Future<void> _open(WidgetTester t, int id, int category,
    {Map<String, dynamic> Function(Map<String, dynamic>)? edit,
    bool settle = true}) async {
  t.view.physicalSize = const Size(420, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final course = _course(id, category: category);
  final client = MockClient((_) async => http.Response.bytes(
      utf8.encode(jsonEncode(edit?.call(course) ?? course)), 200));
  await http.runWithClient(() async {
    await t.pumpWidget(BlocProvider(
      create: (_) => CartBloc(),
      child: MaterialApp(home: CourseDetailPage(id: id)),
    ));
    // کاورِ ویدیو در تست هیچ‌وقت لود نمی‌شود و اسکلتونش تا ابد می‌تپد
    if (settle) {
      await t.pumpAndSettle();
    } else {
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 1));
    }
  }, () => client);
}

void main() {
  group('نامِ هفته', () {
    test('شماره‌ی ردیف حذف و «هفته …» جدا می‌شود', () {
      final n = WeekName.parse('4-دوره دریبلینگ سرعت – پا عوض کردن – هفته اول')!;
      expect(n.main, 'دوره دریبلینگ سرعت – پا عوض کردن');
      expect(n.week, 'هفته اول');
      expect(n.full, 'دوره دریبلینگ سرعت – پا عوض کردن – هفته اول');
    });

    test('نامِ بدونِ هفته دست نمی‌خورد', () {
      expect(WeekName.parse('16-انواع دریبل')!.main, 'انواع دریبل');
      expect(WeekName.parse('16-انواع دریبل')!.week, isNull);
      final split = WeekName.parse('هفته اول / پا عوض کردن')!;
      expect(split.main, 'هفته اول / پا عوض کردن');
      expect(split.week, isNull);
    });

    test('بی‌نام → null و عنوان «هفته N» می‌ماند', () {
      expect(WeekName.parse(null), isNull);
      expect(WeekName.parse('  '), isNull);
      final g = CourseWeekGroup.groupByWeek(
          [CourseWeek(weekNumber: '3', weekName: null, sections: [])]).single;
      expect(g.title, 'هفته 3');
    });
  });

  testWidgets('دوره: تبِ زمان و مکان ندارد، پشتیبان و هدیه دارد', (t) async {
    await _open(t, 9001, 1);
    expect(find.text('زمان و مکان برگزاری'), findsNothing);
    expect(find.text('دوره دریبلینگ سرعت – پا عوض کردن'), findsOneWidget);
    expect(find.text('انواع دریبل'), findsOneWidget);
    expect(find.text('هفته 1'), findsNothing);

    await t.tap(find.text('پشتیبان و هدیه'));
    await t.pumpAndSettle();
    expect(find.text('پشتیبان: پشتیبان عادی'), findsOneWidget);
    expect(find.text('بدون فلش'), findsOneWidget);
    // «بدون فلش» هدیه نیست
    expect(find.text('هدیه‌ی همراه این خرید'), findsNothing);
    expect(find.textContaining('مکان:'), findsNothing);
  });

  testWidgets('کلاس: زمان و مکان دارد', (t) async {
    await _open(t, 9002, 4);
    expect(find.text('جزییات کلاس'), findsOneWidget);
    await t.tap(find.text('زمان و مکان برگزاری'));
    await t.pumpAndSettle();
    expect(find.text('مکان: شرق'), findsOneWidget);
    expect(find.text('زمان برگزاری: یک‌شنبه ۱۸:۳۰'), findsOneWidget);
    expect(find.text('پشتیبان و هدیه'), findsNothing);
  });

  testWidgets('فیلدهای خالیِ دوره نمایش داده نمی‌شوند', (t) async {
    await _open(t, 9103, 1,
        edit: (c) => {
              ...c,
              'course_description': null,
              'course_difficulty': null,
              'week_count': null,
              'detail': {
                ...c['detail'] as Map<String, dynamic>,
                'pre_requirement': null,
                'time_and_location': null,
              },
            });
    expect(find.text('درباره‌ی دوره'), findsNothing);
    expect(find.text('پیش‌نیاز'), findsNothing);
    expect(find.textContaining('سطح:'), findsNothing);
    expect(find.textContaining('تعداد هفته'), findsNothing);
    expect(find.textContaining('مدت دوره'), findsNothing);
    expect(find.text('پشتیبان و هدیه'), findsNothing);
    expect(find.text('برنامه هفتگی'), findsOneWidget);
    expect(find.text('تعداد سکشن: 2'), findsOneWidget);
  });

  testWidgets('عکسِ دوره کامل و زیرِ نوارِ بالا دیده می‌شود', (t) async {
    await _open(t, 9106, 1,
        settle: false, edit: (c) => {...c, 'image': '/media/a.png'});
    final cover = find.byType(FullPicture);
    expect(cover, findsOneWidget);
    expect(t.getTopLeft(cover).dy, greaterThanOrEqualTo(kToolbarHeight));
    expect(t.getSize(cover).height, closeTo(420 * 9 / 16, 1));
  });

  testWidgets('ویدیوی معرفیِ دوره فقط وقتی هست نشان داده می‌شود', (t) async {
    await _open(t, 9104, 1,
        edit: (c) => {...c, 'video': null, 'video_thumbnail': '/media/a.png'});
    expect(find.text('ویدیوی معرفی دوره'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await _open(t, 9105, 1, settle: false, edit: (c) => {
          ...c,
          'video': 'https://a.arvanvod.ir/x/y/h_,k.mp4.list/master.m3u8',
        });
    expect(find.text('ویدیوی معرفی دوره'), findsOneWidget);
  });

  testWidgets('صفحه‌ی مسیر ویدیوی معرفی را نشان می‌دهد', (t) async {
    final client = MockClient((_) async => http.Response.bytes(
        utf8.encode(jsonEncode({
          'id': 77,
          'name_farsi': 'مسیر',
          'video': 'https://a.arvanvod.ir/x/y/h_,k.mp4.list/master.m3u8',
          'video_thumbnail': '/media/a.png',
          'courses': [],
        })),
        200));
    await http.runWithClient(() async {
      await t.pumpWidget(
          const MaterialApp(home: SuperCoursePage(idOrSlug: '77')));
      await t.pump(const Duration(seconds: 1));
    }, () => client);
    expect(find.text('ویدیوی معرفی مسیر'), findsOneWidget);
  });
}
