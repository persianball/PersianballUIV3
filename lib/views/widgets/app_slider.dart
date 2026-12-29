import 'dart:async';
// lib/views/widgets/app_slider.dart
//
// اسلایدرِ گالریِ بک‌اند (`/v1/gallery/slider/`) با دو حالت:
//   • نمایشگرِ بزرگ (>= tablet): هیروی تمام‌عرض
//   • موبایل: یک کارتِ ۱۶:۹ تمام‌عرض، در خانه و دوره‌ها هم‌اندازه.
// عکس و ویدیو همیشه کامل دیده می‌شوند و چیزی بریده نمی‌شود.
//
// `page` تعیین می‌کند اسلایدهای کدام صفحه گرفته شوند؛ دسته‌ی بک‌اند از روی
// همین و اندازه‌ی نمایشگر ساخته می‌شود (site_… برای بزرگ، app_… برای موبایل)
// و فیلتر سمتِ سرور با `?category=` انجام می‌شود.
//
// نوعِ هر اسلاید (`slider_type`) رفتارش را تعیین می‌کند: video پخش می‌شود،
// picture فقط تصویر است، و product/course با ضربه به صفحه‌ی همان آیتم
// می‌روند.
import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_breakpoints.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/constant/app_text_styles.dart';
import 'package:persian_ball/core/slider_link.dart';
import 'package:persian_ball/models/slider_item.dart';
import 'package:persian_ball/services/slider_service.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';
import 'package:persian_ball/views/widgets/slider_video.dart';
import 'package:persian_ball/views/widgets/motion.dart';

class AppSlider extends StatefulWidget {
  const AppSlider({
    super.key,
    required this.page,
    this.desktopHeight,
    this.showScrollHint = false,
    this.onScrollHint,
  });

  /// نسبتِ بنرهایی که ادمین آپلود می‌کند (۱۶۳۵×۸۰۰)؛ تا اندازه‌ی واقعیِ
  /// عکس معلوم شود همین فرض می‌شود تا صفحه نپرد.
  static const double defaultRatio = 1635 / 800;

  static const double videoRatio = 16 / 9;

  /// ارتفاعِ هیرویی که عکس در آن کامل دیده شود، تا سقفِ ۸۰٪ صفحه.
  static double fittedHeight(BuildContext context, double width,
          [double ratio = defaultRatio]) =>
      math.min(width / ratio, MediaQuery.sizeOf(context).height * 0.8);

  /// صفحه‌ای که اسلایدر در آن است؛ دسته‌ی بک‌اند از روی این و اندازه‌ی
  /// نمایشگر انتخاب می‌شود.
  final SliderPage page;

  /// ارتفاعِ ثابتِ هیرو در نمایشگر بزرگ. null → به اندازه‌ی خودِ عکس
  /// ([fittedHeight]).
  final double? desktopHeight;

  /// نمایشِ فلشِ «به پایین اسکرول کن» (فقط صفحه‌ی خانه).
  final bool showScrollHint;
  final VoidCallback? onScrollHint;

  @override
  State<AppSlider> createState() => _AppSliderState();
}

class _AppSliderState extends State<AppSlider>
    with AutomaticKeepAliveClientMixin {
  /// در لیستِ دوره‌ها اسلایدر ردیفِ اول است؛ بدونِ این با هر اسکرول دور
  /// ریخته و با برگشتن (همراهِ ویدیویش) از نو ساخته می‌شد.
  @override
  bool get wantKeepAlive => true;

  int? _category;
  List<SliderItem>? _items;
  bool _waiting = false;
  StreamSubscription<int>? _sub;

  @override
  void initState() {
    super.initState();
    // وقتی واکشیِ پس‌زمینه تمام شد، اسلایدرِ همین‌جا هم تازه می‌شود.
    _sub = SliderService.updates.listen((category) {
      if (!mounted || category != _category) return;
      setState(() {
        _items = SliderService.cached(category);
        _waiting = false;
      });
      _measurePictures();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // با تغییرِ اندازه‌ی پنجره در وب، دسته از app_… به site_… (و برعکس)
    // عوض می‌شود و باید دوباره واکشی شود.
    final int category = SliderCategory.of(widget.page,
        size: MediaQuery.sizeOf(context));
    if (category == _category) return;
    _category = category;

    // اگر از کشِ حافظه/دیسک چیزی داریم فوراً نشان بده؛ سرورِ گالری کند است
    // و انتظار برایش یعنی چند ثانیه اسپینر.
    final cached = SliderService.cached(category);
    _items = cached;
    _waiting = cached == null;
    _measurePictures();

    SliderService.fetchCategory(category).then((fresh) {
      if (!mounted || category != _category) return;
      setState(() {
        _items = fresh;
        _waiting = false;
      });
      _measurePictures();
    }).catchError((_) {
      if (mounted) setState(() => _waiting = false);
    });
  }

  /// نسبتِ عرض به ارتفاعِ کادر: بلندترین اسلاید ملاک است تا هیچ‌کدام بریده
  /// نشود؛ اسلایدهای پهن‌تر در همان کادر کامل جا می‌شوند.
  double get _frameRatio {
    final items = _items ?? const <SliderItem>[];
    if (items.isEmpty) return AppSlider.defaultRatio;
    return items
        .map((i) => i.isVideo
            ? AppSlider.videoRatio
            : _pictureRatios[i.imageUrl] ?? AppSlider.defaultRatio)
        .reduce(math.min);
  }

  void _measurePictures() {
    for (final i in _items ?? const <SliderItem>[]) {
      if (i.isVideo || _pictureRatios.containsKey(i.imageUrl)) continue;
      final stream = pictureThumb(i.imageUrl).resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener((info, _) {
        final ratio = info.image.width / info.image.height;
        info.dispose();
        stream.removeListener(listener);
        if (_pictureRatios[i.imageUrl] == ratio) return;
        _pictureRatios[i.imageUrl] = ratio;
        if (mounted) setState(() {});
      }, onError: (_, __) => stream.removeListener(listener));
      stream.addListener(listener);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
        builder: (context, c) => _build(context, c.maxWidth));
  }

  Widget _build(BuildContext context, double boxWidth) {
    final double width = MediaQuery.of(context).size.width;
    final bool hero = width >= AppBreakpoints.tablet;
    final double heroHeight = widget.desktopHeight ??
        AppSlider.fittedHeight(context, boxWidth, _frameRatio);
    final double cardHeight = _phoneCardHeight(context, boxWidth);

    final items = _items ?? const <SliderItem>[];

    if (_waiting) {
      return _LoadingPlaceholder(
        height: hero ? heroHeight : cardHeight,
        hero: hero,
      );
    }
    if (items.isEmpty) return const SizedBox.shrink();

    // با عوض شدنِ اسلایدها کروسل از نو ساخته می‌شود؛ شماره‌ی اسلایدِ فعلی
    // ممکن است در لیستِ تازه وجود نداشته باشد.
    final key = ValueKey(
        items.map((i) => i.isVideo ? i.videoUrl : i.imageUrl).join('|'));
    return hero
            ? _DesktopHero(
                key: key,
                items: items,
                height: heroHeight,
                showScrollHint: widget.showScrollHint,
                onScrollHint: widget.onScrollHint,
              )
            : _PhoneCarousel(key: key, items: items, cardHeight: cardHeight);
  }
}

// ===================== زمان‌بندیِ رفتن به اسلاید بعد =====================

/// مدت ماندنِ یک اسلاید *تصویری* روی صفحه.
const Duration _kHeroInterval = Duration(seconds: 6);
const Duration _kPhoneInterval = Duration(seconds: 5);

/// سقفِ ماندن روی اسلاید ویدیویی؛ اگر ویدیو لود نشد یا رویدادِ پایانش
/// نرسید، اسلایدر گیر نمی‌کند.
const Duration _kVideoTimeout = Duration(seconds: 45);

/// اسلاید بعدی خودش می‌آید: تصویرها بعد از [_interval] و ویدیوها بعد از
/// اینکه کامل پخش شدند (یا سقفِ [_kVideoTimeout]).
mixin _AutoAdvance<T extends StatefulWidget> on State<T> {
  final CarouselSliderController carousel = CarouselSliderController();
  Timer? _timer;
  int _index = 0;

  List<SliderItem> get slides;
  Duration get _interval;

  bool get _canAdvance =>
      slides.length > 1 &&
      !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => scheduleNext());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// روی اسلاید ویدیویی تایمرِ عادی نداریم؛ فقط تایمرِ ایمنی.
  void scheduleNext() {
    _timer?.cancel();
    if (!mounted || !_canAdvance) return;
    final bool video = slides[_index].isVideo;
    _timer = Timer(video ? _kVideoTimeout : _interval, _advance);
  }

  void _advance() {
    if (!mounted || !_canAdvance) return;
    carousel.nextPage(
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
    );
  }

  /// ویدیوی اسلاید [i] تمام شد؛ فقط اگر همان اسلایدِ روی صفحه باشد جلو می‌رویم.
  void onVideoEnded(int i) {
    if (i != _index) return;
    _timer?.cancel();
    _advance();
  }

  void onPageChanged(int i) {
    setState(() => _index = i);
    scheduleNext();
  }
}

/// نسبتِ واقعیِ عکسِ اسلایدها، به تفکیکِ آدرس.
final Map<String, double> _pictureRatios = {};

/// فاصله‌ی کارتِ موبایل از لبه‌ی صفحه؛ هم‌ردیفِ بقیه‌ی محتوا.
const double _kCardGap = 16;

/// ارتفاعِ کارتِ موبایل: در همه‌ی صفحه‌ها یک کادرِ ۱۶:۹ تمام‌عرض، تا ویدیو
/// دقیقاً پرش کند. در گوشیِ خوابیده از ۷۰٪ صفحه بلندتر نمی‌شود.
double _phoneCardHeight(BuildContext context, double width) => math.min(
    (width - _kCardGap * 2) / AppSlider.videoRatio,
    MediaQuery.sizeOf(context).height * 0.7);

// ===================== هیروی نمایشگرِ بزرگ =====================

class _DesktopHero extends StatefulWidget {
  const _DesktopHero({
    super.key,
    required this.items,
    required this.height,
    required this.showScrollHint,
    this.onScrollHint,
  });

  final List<SliderItem> items;
  final double height;
  final bool showScrollHint;
  final VoidCallback? onScrollHint;

  @override
  State<_DesktopHero> createState() => _DesktopHeroState();
}

class _DesktopHeroState extends State<_DesktopHero> with _AutoAdvance {
  @override
  List<SliderItem> get slides => widget.items;

  @override
  Duration get _interval => _kHeroInterval;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final bool multi = items.length > 1;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CarouselSlider(
              carouselController: carousel,
              options: CarouselOptions(
                height: widget.height,
                viewportFraction: 1.0,
                // جلو رفتن دستِ خودمان است تا ویدیو وسطِ پخش قطع نشود.
                autoPlay: false,
                enableInfiniteScroll: multi,
                scrollPhysics:
                    multi ? null : const NeverScrollableScrollPhysics(),
                onPageChanged: (i, _) => onPageChanged(i),
              ),
              items: [
                for (int i = 0; i < items.length; i++)
                  _HeroSlide(
                    item: items[i],
                    onVideoEnded: multi ? () => onVideoEnded(i) : null,
                  ),
              ],
            ),
          ),
          // نقاط + فلشِ اسکرول، پایینِ هیرو و بیرون از خودِ کروسل تا جابه‌جا نشوند
          Positioned(
            left: 0,
            right: 0,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (multi) _Dots(count: items.length, index: _index, light: true),
                if (widget.showScrollHint) ...[
                  if (multi) const SizedBox(height: 4),
                  _BouncingChevron(onTap: widget.onScrollHint),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// رسانه‌ی یک اسلاید: اگر نوعش video باشد ویدیو پخش می‌شود، وگرنه تصویر.
class _SlideMedia extends StatelessWidget {
  const _SlideMedia({required this.item, this.onVideoEnded});

  final SliderItem item;

  /// وقتی ویدیوی این اسلاید تا آخر پخش شد؛ اسلایدر با آن به اسلاید بعد می‌رود.
  final VoidCallback? onVideoEnded;

  @override
  Widget build(BuildContext context) {
    if (item.isVideo) {
      // بدونِ نوارِ پخش؛ فقط دکمه‌ی صدا (SliderVideo).
      return SliderVideo(
        videoUrl: item.videoUrl!,
        posterUrl: item.imageUrl,
        // تکرار نمی‌شود تا بعدِ پایانِ ویدیو نوبت به اسلاید بعدی برسد.
        looping: onVideoEnded == null,
        onCompleted: onVideoEnded,
      );
    }
    return FullPicture(url: item.imageUrl);
  }
}

class _HeroSlide extends StatelessWidget {
  const _HeroSlide({required this.item, this.onVideoEnded});

  final SliderItem item;
  final VoidCallback? onVideoEnded;

  @override
  Widget build(BuildContext context) {
    final Widget slide = Stack(
      fit: StackFit.expand,
      children: [
        _SlideMedia(item: item, onVideoEnded: onVideoEnded),
        // پرده‌ی تیره فقط برای خوانا شدنِ متن است؛ بدونِ متن عکس را می‌پوشاند
        // IgnorePointer: پرده جلوی دکمه‌ی صدای ویدیو را نگیرد
        if (item.hasCaption)
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xE6101A12), Color(0x22101A12)],
                ),
              ),
            ),
          ),
        if (item.hasCaption)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                  maxWidth: AppBreakpoints.contentMaxWidth),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.headerText != null)
                      Text(
                        item.headerText!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headlineLg.copyWith(
                          color: item.headerColor ?? Colors.white,
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    if (item.text != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        item.text!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyLg.copyWith(
                          color: item.textColor ?? Colors.white70,
                          fontSize: 18,
                        ),
                      ),
                    ],
                    if (item.buttonText != null) ...[
                      const SizedBox(height: 22),
                      _CtaPill(
                        label: item.buttonText!,
                        color: item.buttonColor,
                        onTap: _open(context, item),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    final onTap = _slideTap(context, item);
    if (onTap == null) return slide;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: slide,
      ),
    );
  }
}

// ===================== کروسلِ موبایل =====================

class _PhoneCarousel extends StatefulWidget {
  const _PhoneCarousel(
      {super.key, required this.items, required this.cardHeight});

  final List<SliderItem> items;
  final double cardHeight;

  @override
  State<_PhoneCarousel> createState() => _PhoneCarouselState();
}

class _PhoneCarouselState extends State<_PhoneCarousel> with _AutoAdvance {
  @override
  List<SliderItem> get slides => widget.items;

  @override
  Duration get _interval => _kPhoneInterval;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final bool single = items.length < 2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: widget.cardHeight,
          child: CarouselSlider.builder(
            carouselController: carousel,
            itemCount: items.length,
            options: CarouselOptions(
              height: widget.cardHeight,
              viewportFraction: 1,
              // جلو رفتن دستِ خودمان است تا ویدیو وسطِ پخش قطع نشود.
              autoPlay: false,
              // حلقه‌ی بی‌پایان، تنها اسلاید را دو طرفِ خودش هم تکرار می‌کند
              // و یک بنر سه‌تا دیده می‌شود.
              enableInfiniteScroll: !single,
              scrollPhysics:
                  single ? const NeverScrollableScrollPhysics() : null,
              onPageChanged: (i, _) => onPageChanged(i),
            ),
            itemBuilder: (context, i, _) => _PhoneCard(
              item: items[i],
              // تنها ویدیو اسلایدِ بعدی ندارد؛ null یعنی خودش تکرار شود
              onVideoEnded: single ? null : () => onVideoEnded(i),
            ),
          ),
        ),
        if (!single) ...[
          const SizedBox(height: 14),
          _Dots(count: items.length, index: _index),
        ],
      ],
    );
  }
}

class _PhoneCard extends StatelessWidget {
  const _PhoneCard({required this.item, this.onVideoEnded});

  final SliderItem item;
  final VoidCallback? onVideoEnded;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: _slideTap(context, item),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: _kCardGap),
        decoration: ShapeDecoration(
          shape: AppShapes.border(AppShapes.rXl),
          shadows: AppColor.floatingShadow,
        ),
        child: SquircleClip(
          radius: AppShapes.rXl,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _SlideMedia(item: item, onVideoEnded: onVideoEnded),
              if (item.hasCaption)
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [Color(0xD9101A12), Color(0x00101A12)],
                      ),
                    ),
                  ),
                ),
              if (item.hasCaption)
                Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.headerText != null)
                          Text(
                            item.headerText!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineMd.copyWith(
                              color: item.headerColor ?? Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        if (item.text != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              item.text!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyMd.copyWith(
                                color: item.textColor ?? Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        if (item.buttonText != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _CtaPill(
                              label: item.buttonText!,
                              color: item.buttonColor,
                              dense: true,
                              onTap: _open(context, item),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================== اجزای مشترک =====================

VoidCallback? _open(BuildContext context, SliderItem item) =>
    SliderLink.hasTarget(item) ? () => SliderLink.open(context, item) : null;

/// اسلایدِ دکمه‌دار فقط از دکمه‌اش باز می‌شود؛ بدونِ دکمه، از همه‌جایش.
VoidCallback? _slideTap(BuildContext context, SliderItem item) =>
    item.buttonText == null ? _open(context, item) : null;


class _CtaPill extends StatelessWidget {
  const _CtaPill(
      {required this.label, this.color, this.dense = false, this.onTap});

  final VoidCallback? onTap;

  final String label;
  final Color? color;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return _pill();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _pill(),
      ),
    );
  }

  Widget _pill() {
    final bg = color ?? AppColor.pitchGreen;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 12 : 20,
        vertical: dense ? 6 : 12,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Estedad',
              fontSize: dense ? 11 : 14,
              fontWeight: FontWeight.w700,
              color: _onColor(bg),
            ),
          ),
          SizedBox(width: dense ? 4 : 8),
          Icon(Icons.arrow_back_rounded,
              size: dense ? 14 : 18, color: _onColor(bg)),
        ],
      ),
    );
  }

  static Color _onColor(Color bg) =>
      bg.computeLuminance() > 0.6 ? AppColor.ink : Colors.white;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, this.light = false});

  final int count;
  final int index;

  /// روی هیروی تیره: نقاطِ روشن.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final Color active = light ? Colors.white : AppColor.pitchGreen;
    final Color idle =
        light ? Colors.white.withOpacity(0.45) : AppColor.lineStrong;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == index ? active : idle,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

class _BouncingChevron extends StatefulWidget {
  const _BouncingChevron({this.onTap});
  final VoidCallback? onTap;

  @override
  State<_BouncingChevron> createState() => _BouncingChevronState();
}

class _BouncingChevronState extends State<_BouncingChevron>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    // RepaintBoundary: این فلش هر فریم جابه‌جا می‌شود؛ بدونِ مرزِ رسمِ
    // جداگانه، کلِ هیرو (و لایه‌ی روی ویدیو) هر فریم دوباره رسم می‌شد —
    // روی وب این یعنی رسمِ تمام‌عرض ۶۰ بار در ثانیه فقط برای یک آیکنِ
    // ۴۰ پیکسلی.
    return RepaintBoundary(
      child: IconButton(
        onPressed: widget.onTap,
        icon: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, reduceMotion ? 0 : 6 * _c.value),
            child: child,
          ),
          child: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Colors.white70, size: 40),
        ),
      ),
    );
  }
}

class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder({required this.height, required this.hero});

  final double height;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    if (hero) {
      return SkeletonBox(
        height: height,
        borderRadius: BorderRadius.zero,
      );
    }
    return SizedBox(
      height: height,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _kCardGap),
          child: SkeletonBox(
            height: height,
            borderRadius: AppShapes.radius(AppShapes.rXl),
          ),
        ),
      ),
    );
  }
}
