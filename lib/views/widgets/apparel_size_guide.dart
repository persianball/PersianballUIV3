// lib/views/widgets/apparel_size_guide.dart
//
// راهنمای سایزِ لباس. قالبش مثلِ راهنمای کفش است ولی متن، روشِ اندازه‌گیری و
// جدولش جداست: لباس از روی دورِ سینه انتخاب می‌شود، نه طولِ پا.
import 'package:flutter/material.dart';

import 'package:persian_ball/constant/apparel_size_chart.dart';
import 'package:persian_ball/constant/app_breakpoints.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/views/widgets/app_buttons.dart';
import 'package:persian_ball/views/widgets/shoe_size_guide.dart'
    show showSizeGuideSheet;

/// [availability]: سایزهای همین محصول، همان‌طور که سرور نوشته → موجود بودن.
/// [onPick] با همان نوشته‌ی سرور صدا زده می‌شود.
Future<void> showApparelSizeGuide(
  BuildContext context, {
  required Map<String, bool> availability,
  String? selectedSize,
  ValueChanged<String>? onPick,
}) =>
    showSizeGuideSheet(
      context,
      ApparelSizeGuide(
        availability: availability,
        selectedSize: selectedSize,
        onPick: onPick,
      ),
    );

class ApparelSizeGuide extends StatefulWidget {
  const ApparelSizeGuide({
    super.key,
    required this.availability,
    this.selectedSize,
    this.onPick,
  });

  final Map<String, bool> availability;
  final String? selectedSize;
  final ValueChanged<String>? onPick;

  @override
  State<ApparelSizeGuide> createState() => _ApparelSizeGuideState();
}

class _ApparelSizeGuideState extends State<ApparelSizeGuide> {
  static final int _min = ApparelSizeChart.rows.first.chestMin;
  static final int _max = ApparelSizeChart.rows.last.chestMax;

  late int _chest = _middle(
      ApparelSizeChart.bySize(widget.selectedSize ?? '') ??
          ApparelSizeChart.bySize('M')!);

  static int _middle(ApparelSizeRow r) => (r.chestMin + r.chestMax) ~/ 2;

  void _set(int cm) => setState(() => _chest = cm.clamp(_min, _max));

  /// سایزِ همین محصول که با ردیفِ جدول یکی است (XXL ≡ 2XL)
  String? _offered(ApparelSizeRow r) {
    for (final s in widget.availability.keys) {
      if (ApparelSizeChart.normalize(s) == r.size) return s;
    }
    return null;
  }

  static TextStyle _style(double size, Color color,
          [FontWeight weight = FontWeight.w500]) =>
      TextStyle(
          fontFamily: 'Estedad',
          fontSize: size,
          height: 1.6,
          fontWeight: weight,
          color: color);

  @override
  Widget build(BuildContext context) {
    final match = ApparelSizeChart.forChest(_chest);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(context),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    16, 4, 16, 20 + MediaQuery.of(context).viewPadding.bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _finder(match),
                    const SizedBox(height: 18),
                    Text('جدولِ سایزِ لباس',
                        style: _style(14, AppColor.ink, FontWeight.w800)),
                    const SizedBox(height: 8),
                    _table(match),
                    const SizedBox(height: 14),
                    _tip(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
        child: Column(
          children: [
            if (MediaQuery.of(context).size.width < AppBreakpoints.tablet)
              Container(
                width: 46,
                height: 5,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: const ShapeDecoration(
                    color: AppColor.line, shape: StadiumBorder()),
              ),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsetsDirectional.only(start: 8, end: 10),
                  decoration: const ShapeDecoration(
                      color: AppColor.pitchGreenSoft, shape: CircleBorder()),
                  child: const Icon(Icons.checkroom_rounded,
                      color: AppColor.pitchGreen, size: 22),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('راهنمای سایزِ لباس',
                          style: _style(16, AppColor.ink, FontWeight.w800)),
                      Text('سایزِ لباس با دورِ سینه انتخاب می‌شود',
                          style: _style(11.5, AppColor.inkMuted)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'بستن',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon:
                      const Icon(Icons.close_rounded, color: AppColor.inkMuted),
                ),
              ],
            ),
          ],
        ),
      );

  static const _steps = [
    'متر را دورِ پهن‌ترین جای سینه، زیرِ بغل، بچرخان.',
    'متر افقی باشد؛ نه شل و نه سفت.',
    'صاف بایست، عادی نفس بکش و عدد را بخوان.',
  ];

  Widget _finder(ApparelSizeRow? match) => Container(
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: AppColor.card,
          shape: AppShapes.border(AppShapes.rLg),
          shadows: AppColor.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('سایزت را پیدا کن',
                style: _style(14, AppColor.ink, FontWeight.w800)),
            const SizedBox(height: 6),
            for (int i = 0; i < _steps.length; i++)
              Text('${_fa(i + 1)}. ${_steps[i]}',
                  style: _style(11.5, AppColor.ink)),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('دورِ سینه‌ی من', style: _style(12.5, AppColor.inkMuted)),
                const Spacer(),
                IconButton(
                  tooltip: 'کم کردن',
                  onPressed: () => _set(_chest - 1),
                  icon: const Icon(Icons.remove_rounded, size: 18),
                ),
                SizedBox(
                  width: 82,
                  child: Text('${_fa(_chest)} سانت',
                      textAlign: TextAlign.center,
                      style: _style(15, AppColor.ink, FontWeight.w800)),
                ),
                IconButton(
                  tooltip: 'زیاد کردن',
                  onPressed: () => _set(_chest + 1),
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
              ],
            ),
            Slider(
              value: _chest.toDouble(),
              min: _min.toDouble(),
              max: _max.toDouble(),
              divisions: _max - _min,
              activeColor: AppColor.pitchGreen,
              inactiveColor: AppColor.line,
              semanticFormatterCallback: (v) => '${_fa(v.round())} سانتی‌متر',
              onChanged: (v) => _set(v.round()),
            ),
            if (match != null) _recommendation(match),
          ],
        ),
      );

  Widget _recommendation(ApparelSizeRow r) {
    final offered = _offered(r);
    final bool inStock = offered != null && widget.availability[offered]!;
    final bool selected = offered != null && offered == widget.selectedSize;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        color: AppColor.pitchGreenSoft,
        shape: AppShapes.border(AppShapes.rMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('سایزِ پیشنهادی', style: _style(11, AppColor.inkMuted)),
          Text(r.size,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              style: _style(24, AppColor.pitchGreen, FontWeight.w900)),
          Text(
            offered == null
                ? 'این مدل در این سایز تولید نمی‌شود'
                : (inStock
                    ? 'در این مدل موجود است'
                    : 'در این مدل فعلاً ناموجود است'),
            style: _style(
                12,
                offered == null
                    ? AppColor.inkMuted
                    : (inStock ? AppColor.success : AppColor.danger),
                FontWeight.w600),
          ),
          if (inStock && widget.onPick != null) ...[
            const SizedBox(height: 10),
            GradientButton(
              label: selected ? 'انتخاب شده' : 'انتخابِ سایزِ ${r.size}',
              height: 42,
              fontSize: 13,
              enabled: !selected,
              onPressed: selected
                  ? null
                  : () {
                      widget.onPick!(offered);
                      Navigator.of(context).maybePop();
                    },
            ),
          ],
        ],
      ),
    );
  }

  Widget _table(ApparelSizeRow? match) => Container(
        decoration: ShapeDecoration(
          color: AppColor.card,
          shape: AppShapes.border(AppShapes.rLg),
          shadows: AppColor.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _tableRow('سایز', 'دورِ سینه (سانت)', header: true),
            for (final r in ApparelSizeChart.rows)
              InkWell(
                onTap: () => _set(_middle(r)),
                child: _tableRow(
                    r.size, '${_fa(r.chestMin)} تا ${_fa(r.chestMax)}',
                    active: r == match),
              ),
          ],
        ),
      );

  Widget _tableRow(String a, String b,
      {bool header = false, bool active = false}) {
    final style = _style(
        header ? 11.5 : 13,
        header
            ? AppColor.inkMuted
            : (active ? AppColor.pitchGreen : AppColor.ink),
        header || active ? FontWeight.w700 : FontWeight.w500);
    return Container(
      color: header
          ? AppColor.cardMuted
          : (active ? AppColor.pitchGreenSoft : null),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
      child: Row(
        children: [
          Expanded(child: Text(a, textAlign: TextAlign.center, style: style)),
          Expanded(child: Text(b, textAlign: TextAlign.center, style: style)),
        ],
      ),
    );
  }

  Widget _tip() => Container(
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(
          color: AppColor.warning.withValues(alpha: 0.10),
          shape: AppShapes.border(AppShapes.rMd),
        ),
        child: Text(
          'لباسِ تمرین را آزادتر دوست داری یا بینِ دو سایزی؟ سایزِ بزرگ‌تر را '
          'بردار.',
          style: _style(11.5, AppColor.ink),
        ),
      );

  static String _fa(int n) {
    const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }
}
