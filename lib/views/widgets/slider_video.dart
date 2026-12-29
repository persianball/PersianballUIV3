// lib/views/widgets/slider_video.dart
//
// ویدیوی اسلایدرِ خانه. اسلایدر یک «ویترین» است نه پخش‌کننده: نوارِ پخش،
// دکمه‌ی توقف و تمام‌صفحه‌ی Chewie اینجا فقط شلوغی بود. ویدیو بی‌صدا و
// خودکار پخش می‌شود، کامل و بدونِ برش دیده می‌شود و تنها کنترل یک دکمه‌ی
// صدا در گوشه‌ی بالا-راست است.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/services/hls_quality.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';

class SliderVideo extends StatefulWidget {
  const SliderVideo({
    super.key,
    required this.videoUrl,
    this.posterUrl = '',
    this.looping = false,
    this.onCompleted,
  });

  final String videoUrl;

  /// عکسِ اسلاید؛ تا شروعِ پخش (یا اگر ویدیو لود نشد) دیده می‌شود.
  final String posterUrl;

  /// برای اسلایدری که بعدِ پایانِ ویدیو جلو می‌رود باید false باشد.
  final bool looping;

  /// یک‌بار، وقتی پخش به انتهای ویدیو رسید.
  final VoidCallback? onCompleted;

  @override
  State<SliderVideo> createState() => _SliderVideoState();
}

class _SliderVideoState extends State<SliderVideo> {
  VideoPlayerController? _video;
  bool _failed = false;
  bool _completed = false;
  bool _started = false;

  /// خبرِ اسکرول‌های بالاسر؛ ویدیوی بیرون از دید نباید پخش شود.
  Listenable? _scrolls;
  bool _tabActive = true;
  bool _checkQueued = false;

  /// پخشِ خودکار در مرورگر فقط بی‌صدا مجاز است؛ صدا را کاربر باز می‌کند.
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // تبِ پنهان و صفحه‌ی زیرِ صفحه‌ی دیگر TickerMode شان خاموش است
    _tabActive = TickerMode.of(context);
    _scrolls?.removeListener(_queueCheck);
    final positions = <Listenable>[];
    var scrollable = Scrollable.maybeOf(context);
    while (scrollable != null) {
      positions.add(scrollable.position);
      scrollable = Scrollable.maybeOf(scrollable.context);
    }
    _scrolls = Listenable.merge(positions)..addListener(_queueCheck);
    _queueCheck();
  }

  /// خبرِ اسکرول پیش از چیدمانِ تازه می‌رسد؛ سنجیدن بعد از همان فریم است.
  void _queueCheck() {
    if (_checkQueued) return;
    _checkQueued = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _checkQueued = false;
        _syncPlayback();
      })
      ..ensureVisualUpdate();
  }

  /// دستِ‌کم یک‌چهارمِ ارتفاعِ ویدیو روی صفحه است.
  bool get _onScreen {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final rect = MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final seen = rect.intersect(screen);
    return seen.width > 0 && seen.height > rect.height / 4;
  }

  /// دیکودِ ویدیوی دیده‌نشده (اسکرول‌شده یا در تبِ دیگر) اسکرولِ گوشی را
  /// تکه‌تکه می‌کرد.
  void _syncPlayback() {
    final vc = _video;
    if (!mounted || vc == null) return;
    final wanted = _tabActive && _onScreen;
    if (wanted == vc.value.isPlaying) return;
    if (!wanted) {
      vc.pause();
    } else if (!_completed) {
      vc.play();
    }
  }

  @override
  void didUpdateWidget(covariant SliderVideo old) {
    super.didUpdateWidget(old);
    if (old.videoUrl != widget.videoUrl) {
      _disposeVideo();
      _completed = false;
      _failed = false;
      _started = false;
      _init();
    }
  }

  /// روی گوشی اسلایدر کوچک است؛ پخش‌کننده‌ی خودکار تا ۱۰۸۰p بالا می‌رفت و
  /// دیکودِ بی‌وقفه‌اش گوشی را گرم می‌کرد. همان ویدیو با سقفِ ۴۸۰p.
  static const int _phoneHeight = 480;

  Future<String> _source(String url) async {
    final bool handheld = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!handheld || !HlsQuality.isHls(url)) return url;
    final variants = await HlsQuality.variants(url);
    return HlsQuality.closest(variants, _phoneHeight)?.url ?? url;
  }

  Future<void> _init() async {
    final String url = widget.videoUrl;
    final source = await _source(url);
    // در این فاصله ممکن است اسلاید عوض یا بسته شده باشد
    if (!mounted || url != widget.videoUrl) return;
    final vc = VideoPlayerController.networkUrl(Uri.parse(source));
    try {
      await vc.initialize();
      if (!mounted) {
        vc.dispose();
        return;
      }
      await vc.setVolume(_muted ? 0 : 1);
      await vc.setLooping(widget.looping);
      vc.addListener(_onTick);
      setState(() => _video = vc);
      _queueCheck();
    } catch (_) {
      vc.dispose();
      if (mounted) setState(() => _failed = true);
    }
  }

  /// video_player رویدادِ «تمام شد» ندارد؛ از روی موقعیت تشخیص داده می‌شود.
  void _onTick() {
    final v = _video?.value;
    if (v == null || !v.isInitialized) return;
    if (!_started && v.position > Duration.zero) {
      setState(() => _started = true);
    }
    if (_completed || widget.looping) return;
    if (v.duration > Duration.zero && v.position >= v.duration) {
      _completed = true;
      widget.onCompleted?.call();
    }
  }

  void _toggleMute() {
    final vc = _video;
    if (vc == null) return;
    setState(() => _muted = !_muted);
    vc.setVolume(_muted ? 0 : 1);
  }

  void _disposeVideo() {
    _video?.removeListener(_onTick);
    _video?.dispose();
    _video = null;
  }

  @override
  void dispose() {
    _scrolls?.removeListener(_queueCheck);
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vc = _video;
    const black = ColoredBox(color: Colors.black);
    final Widget? poster = widget.posterUrl.isEmpty
        ? null
        : FullPicture(url: widget.posterUrl, fallback: black);
    if (_failed) return poster ?? black;
    const spinner = Center(
      child: SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
            strokeWidth: 2, color: AppColor.pitchGreen),
      ),
    );
    if (vc == null) {
      return Stack(
          fit: StackFit.expand, children: [poster ?? black, spinner]);
    }

    final Size size = vc.value.size;
    return Stack(
      fit: StackFit.expand,
      children: [
        // کادرِ اسلایدر خودش ۱۶:۹ است؛ نوارِ سیاه فقط برای ویدیوی نسبتِ دیگر
        ColoredBox(
          color: Colors.black,
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.center,
            child: SizedBox(
              width: size.width > 0 ? size.width : 16,
              height: size.height > 0 ? size.height : 9,
              // در وب، عنصرِ ویدیو ضربه را برای خودش برمی‌دارد و اسلاید
              // هیچ‌وقت باز نمی‌شود
              child: IgnorePointer(child: VideoPlayer(vc)),
            ),
          ),
        ),
        // تا اولین فریمِ پخش، به‌جای کادرِ سیاه همان عکس می‌ماند
        if (!_started && poster != null) poster,
        // «بالا-راست» یعنی راستِ فیزیکی، نه شروعِ متن؛ پس Positioned.right
        Positioned(
          top: 12,
          right: 12,
          child: _MuteButton(muted: _muted, onTap: _toggleMute),
        ),
      ],
    );
  }
}

class _MuteButton extends StatelessWidget {
  const _MuteButton({required this.muted, required this.onTap});

  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: muted ? 'روشن کردنِ صدا' : 'قطعِ صدا',
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white24),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, a) =>
                  ScaleTransition(scale: a, child: child),
              child: Icon(
                muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                key: ValueKey(muted),
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
