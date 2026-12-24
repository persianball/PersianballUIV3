import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_ball/bloc/address/address_bloc.dart';
import 'package:persian_ball/bloc/address/address_event.dart';
import 'package:persian_ball/bloc/address/address_state.dart';
import 'package:persian_ball/models/address_model.dart';
import 'package:persian_ball/views/screens/address_selection_page.dart';

/// بلاکی که به‌جای شبکه، لیستِ ثابت برمی‌گرداند.
class _FakeAddressBloc extends Bloc<AddressEvent, AddressState>
    implements AddressBloc {
  _FakeAddressBloc(List<AddressModel> items)
      : super(AddressLoaded(list: items)) {
    on<LoadAddresses>((e, emit) => emit(AddressLoaded(list: items)));
  }
}

final _addresses = [
  for (int i = 1; i <= 3; i++)
    AddressModel(
      id: i,
      postalCode: '123456789$i',
      address: 'تهران، خیابان آزادی، کوچه‌ی $i، پلاک ${i * 4}',
      receiverMobilePhone: '0912000000$i',
      addressName: 'آدرس $i',
      city: 'تهران',
      province: 'تهران',
      defaultAddress: i == 1,
    ),
];

Future<void> _pump(WidgetTester t, Size size,
    {List<AddressModel>? items}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(BlocProvider<AddressBloc>(
    create: (_) => _FakeAddressBloc(items ?? _addresses),
    child: const MaterialApp(home: AddressSelectionPage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('دسکتاپ: پوسته‌ی ۱۰۸۰ با دو ستون کارت و ستونِ کناری', (t) async {
    await _pump(t, const Size(1600, 1000));
    // کارت‌ها تمام‌عرضِ ۱۶۰۰ نیستند
    final card = t.getRect(find.text('آدرس 1').first);
    expect(card.left, greaterThan(200));
    // ستونِ کناری و دکمه‌ی پرداخت
    expect(find.text('ارسال به'), findsOneWidget);
    // آدرسِ پیش‌فرض خودکار انتخاب شده: کارت + ستونِ کناری
    expect(find.text('یکی از آدرس‌ها را انتخاب کن'), findsNothing);
    expect(find.text('آدرس 1'), findsNWidgets(2));
    expect(find.byType(FloatingActionButton), findsNothing);
    // دو کارت در یک ردیف
    final c1 = t.getRect(find.text('آدرس 1').first);
    final c2 = t.getRect(find.text('آدرس 2'));
    expect((c1.top - c2.top).abs(), lessThan(2));

    await t.tap(find.text('آدرس 2'));
    await t.pumpAndSettle();
    expect(find.text('آدرس 2'), findsNWidgets(2)); // کارت + ستونِ کناری
  });

  testWidgets('موبایل: دکمه‌ی پرداخت تمام‌عرض، افزودن در نوارِ بالا', (t) async {
    await _pump(t, const Size(390, 844));
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byTooltip('افزودن آدرس'), findsOneWidget);
    expect(find.text('ارسال به'), findsNothing);
    final w = t.getSize(find.widgetWithText(ElevatedButton, 'نهایی‌سازی و پرداخت')).width;
    expect(w, greaterThan(340)); // ۳۹۰ − حاشیه‌ها
  });

  bool canPay(WidgetTester t) =>
      t
          .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'نهایی‌سازی و پرداخت'))
          .onPressed !=
      null;

  testWidgets('آدرسِ موجود خودکار انتخاب می‌شود، حتی بدونِ پیش‌فرض', (t) async {
    await _pump(t, const Size(390, 844), items: _addresses.sublist(1));
    expect(canPay(t), isTrue);
    expect(t.widget<Radio<int>>(find.byType(Radio<int>).first).groupValue, 2);
  });

  testWidgets('بدونِ آدرس، پرداخت بسته می‌ماند', (t) async {
    await _pump(t, const Size(390, 844), items: const []);
    expect(canPay(t), isFalse);
  });
}
