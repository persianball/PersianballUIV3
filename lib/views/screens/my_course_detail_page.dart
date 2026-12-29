// lib/views/screens/my_course_detail_page.dart
//
// صفحه‌ی تماشای دوره‌ی خریداری‌شده.
//
// چیدمان: پخش‌کننده در یک SliverAppBarِ سنجاق‌شده (همیشه دیده می‌شود و با
// اسکرول بریده نمی‌شود)، محتوای دوره زیرِ آن اسکرول می‌کند و فهرستِ کاملِ
// هفته‌ها/ویدیوها در یک باتم‌شیتِ کشیدنی باز می‌شود.
//
// پیشرفتِ تماشا از [CourseProgressService] می‌آید (همان سرویسی که صفحه‌ی
// معرفیِ دوره استفاده می‌کند)، پس با بازکردنِ صفحه دقیقاً همان ویدیویی که
// کاربر آخرین‌بار می‌دید، از همان ثانیه‌ای که رها کرده بود، بارگذاری می‌شود.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:persian_ball/views/widgets/pull_to_refresh.dart';
import 'package:persian_ball/services/course_service.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'package:persian_ball/constant/app_breakpoints.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/models/course_models.dart';
import 'package:persian_ball/services/course_progress_service.dart';
import 'package:persian_ball/services/hls_quality.dart';
import 'package:persian_ball/views/widgets/app_buttons.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';
import 'package:persian_ball/views/widgets/course_lesson_list.dart';
import 'package:persian_ball/views/widgets/motion.dart';
import 'package:persian_ball/views/widgets/rich_description.dart';
import 'package:persian_ball/views/widgets/lesson_drill_images.dart';
import 'package:persian_ball/views/widgets/shimmer.dart';
import 'package:persian_ball/views/widgets/player/glass_player_model.dart';
import 'package:persian_ball/views/widgets/player/glass_video_player.dart';

/// ثانیه‌های شمارشِ معکوسِ «درسِ بعدی» بعد از تمام‌شدنِ یک ویدیو.
const int _kAutoNextSeconds = 6;

/// ارتفاعِ کارتِ نوارِ «در ادامه» — تصویر ۸۸ + عنوانِ دو خطی + نامِ هفته.
const double _kUpNextCardHeight = 166;

class MyCourseDetailPage extends StatefulWidget {
  final MyCourse myCourse;
  const MyCourseDetailPage({super.key, required this.myCourse});

  @override
  State<MyCourseDetailPage> createState() => _MyCourseDetailPageState();
}

class _MyCourseDetailPageState extends State<MyCourseDetailPage> {
  late MyCourse _course = widget.myCourse;

  late List<CourseLesson> _lessons =
      flattenLessons(_course.courseDetail.detail.weeks);

  /// پیشرفت و درسِ فعلی به‌صورت Listenable نگه داشته می‌شوند تا فهرستِ
  /// درس‌ها (چه در شیت، چه در ستونِ دسکتاپ) بدون rebuildِ کلِ صفحه
  /// به‌روز شود — شیت حتی وقتی باز است زنده می‌ماند.
  final ValueNotifier<CourseProgress> _progress =
      ValueNotifier(CourseProgress.empty);
  final ValueNotifier<String?> _currentKey = ValueNotifier(null);

  final ScrollController _scroll = ScrollController();

  VideoPlayerController? _video;

  /// وضعیتِ پخش‌کننده‌ی شیشه‌ای (کادرِ کوچک و تمام‌صفحه هر دو به این گوش
  /// می‌دهند)
  final GlassPlayerModel _player = GlassPlayerModel();

  CourseLesson? _current;

  /// کیفیت‌های m3u8ِ درسِ فعلی؛ null در [_quality] یعنی خودکار.
  List<HlsVariant> _variants = const [];
  HlsVariant? _quality;

  bool _booting = true;

  /// پوششِ «درسِ بعدی» که بعد از پایانِ ویدیو با شمارشِ معکوس ظاهر می‌شود.
  CourseLesson? _nextUp;
  int _countdown = _kAutoNextSeconds;
  Timer? _countdownTimer;

  Duration _lastReported = Duration.zero;
  bool _reachedEnd = false;

  int get _courseId => _course.courseDetail.id;

  @override
  void initState() {
    super.initState();
    _player
      ..setInfo(
          title: _course.courseDetail.courseTitle,
          poster: _coursePoster)
      ..onQuality = _setQuality
      ..onBack = () {
        Navigator.of(context).maybePop();
      }
      ..onLessons = _openLessons
      ..onNext = () {
        final n = _neighbour(1);
        if (n != null) _play(n);
      }
      ..onPrevious = () {
        final p = _neighbour(-1);
        if (p != null) _play(p);
      }
      ..onRetry = () {
        final l = _current;
        if (l != null) _play(l);
      }
      ..onPlayNextNow = () {
        final t = _nextUp;
        _cancelAutoNext();
        if (t != null) _play(t);
      }
      ..onCancelNext = _cancelAutoNext;
    _boot();
  }

  /// درس‌ها و عکس‌های تازه از سرور؛ ویدیویی که در حال پخش است قطع نمی‌شود.
  Future<bool> _refresh() async {
    final MyCourse? fresh;
    try {
      fresh = await CourseService.findUserCourse(context, _course.courseId);
    } catch (_) {
      return false;
    }
    if (fresh == null) return false;
    if (!mounted) return true;
    setState(() {
      _course = fresh!;
      _lessons = flattenLessons(_course.courseDetail.detail.weeks);
      final playing = _current?.progressKey;
      for (final l in _lessons) {
        if (l.progressKey == playing) _current = l;
      }
    });
    return true;
  }

  String? get _coursePoster {
    final d = _course.courseDetail;
    return d.videoThumbnail ?? (d.images.isNotEmpty ? d.images.first : d.image);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _flushProgress();
    _video?.removeListener(_onTick);
    _player.attach(null);
    _player.dispose();
    _video?.dispose();
    _scroll.dispose();
    _progress.dispose();
    _currentKey.dispose();
    super.dispose();
  }

  // ==================== بارگذاری و پیشرفت ====================

  Future<void> _boot() async {
    final loaded = await CourseProgressService.load(_courseId);
    final progress = await _importLegacyProgress(loaded);
    if (!mounted) return;
    _progress.value = progress;

    final start = _resumeTarget(progress);
    setState(() => _booting = false);
    if (start != null) {
      await _play(start, autoPlay: false);
    }
  }

  /// نسخه‌ی قدیمیِ صفحه فقط شماره‌ی درس‌های دیده‌شده را ذخیره می‌کرد؛ آن‌ها
  /// یک‌بار به سرویسِ پیشرفت منتقل می‌شوند تا کاربر تیک‌هایش را از دست ندهد.
  Future<CourseProgress> _importLegacyProgress(CourseProgress current) async {
    if (current.videos.isNotEmpty) return current;
    final prefs = await SharedPreferences.getInstance();
    final legacyKey = 'watchedVideos_$_courseId';
    final legacy = prefs.getStringList(legacyKey);
    if (legacy == null || legacy.isEmpty) return current;

    final indices = legacy
        .map(int.tryParse)
        .whereType<int>()
        .where((i) => i >= 0 && i < _lessons.length)
        .toList()
      ..sort();

    var progress = current;
    for (final i in indices) {
      final lesson = _lessons[i];
      progress = await CourseProgressService.setSeen(
        _courseId,
        key: lesson.progressKey,
        title: lesson.title,
        weekNumber: lesson.weekNumber,
        seen: true,
      );
    }
    await prefs.remove(legacyKey);
    return progress;
  }

  /// ویدیویی که صفحه باید با آن باز شود: آخرین ویدیوی دیده‌شده، وگرنه
  /// اولین درسِ تماشا‌نشده، وگرنه اولین درسِ قابلِ پخش.
  CourseLesson? _resumeTarget(CourseProgress progress) {
    final last = progress.lastKey;
    if (last != null) {
      for (final lesson in _lessons) {
        if (lesson.playable && lesson.progressKey == last) return lesson;
      }
    }
    for (final lesson in _lessons) {
      if (lesson.playable && !progress.isSeen(lesson.progressKey)) return lesson;
    }
    for (final lesson in _lessons) {
      if (lesson.playable) return lesson;
    }
    return null;
  }

  CourseLesson? _neighbour(int step) {
    final current = _current;
    if (current == null) return null;
    for (int i = current.flatIndex + step;
        i >= 0 && i < _lessons.length;
        i += step) {
      if (_lessons[i].playable) return _lessons[i];
    }
    return null;
  }

  /// درسی که دکمه‌ی «ادامه‌ی تماشا» باید ببرد: نیمه‌تمامِ فعلی، وگرنه
  /// اولین درسِ تماشا‌نشده.
  CourseLesson? get _continueTarget {
    final progress = _progress.value;
    final current = _current;
    if (current != null) {
      final watched = progress.of(current.progressKey);
      if (watched != null && watched.resumable) return current;
    }
    for (final lesson in _lessons) {
      if (lesson.playable && !progress.isSeen(lesson.progressKey)) return lesson;
    }
    return current;
  }

  // ==================== پخش ====================

  /// عوض کردنِ کیفیت: همان درس از همان ثانیه با playlistِ کیفیتِ انتخابی.
  Future<void> _setQuality(HlsVariant? q) async {
    final lesson = _current;
    final video = _video;
    if (lesson == null || q == _quality) return;
    HlsQuality.savePreferredHeight(q?.height);
    final at = video?.value.position;
    final wasPlaying = video?.value.isPlaying ?? false;
    setState(() => _quality = q);
    _player.setQualityState(switching: true);
    await _play(lesson, autoPlay: wasPlaying, startAt: at, keepQuality: true);
  }

  Future<void> _play(
    CourseLesson lesson, {
    bool autoPlay = true,
    Duration? startAt,
    bool keepQuality = false,
  }) async {
    if (!lesson.playable) return;

    _cancelAutoNext();
    _flushProgress();
    _video?.removeListener(_onTick);
    final oldVideo = _video;

    setState(() {
      _current = lesson;
      _video = null;
    });
    _player
      ..attach(null)
      ..setInfo(
          title: lesson.title,
          subtitle: lesson.weekTitle,
          poster: lesson.section.videoThumbnail ?? _coursePoster)
      ..setStatus(loading: true, clearError: true)
      ..setNeighbours(
          hasNext: _neighbour(1) != null, hasPrevious: _neighbour(-1) != null);
    _currentKey.value = lesson.progressKey;
    _lastReported = Duration.zero;
    _reachedEnd = false;

    await oldVideo?.dispose();

    try {
      // کیفیتِ دلخواهِ قبلیِ کاربر روی درسِ تازه هم اعمال می‌شود.
      if (!keepQuality) {
        final results = await Future.wait([
          HlsQuality.variants(lesson.videoUrl),
          HlsQuality.preferredHeight(),
        ]);
        if (!mounted) return;
        final variants = results[0] as List<HlsVariant>;
        _variants = variants;
        _quality = HlsQuality.closest(variants, results[1] as int?);
      }
      _player.setQualityState(
          variants: _variants,
          quality: _quality,
          clearQuality: _quality == null,
          switching: false);
      final url = _quality?.url ?? lesson.videoUrl;
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      // ادامه از محلِ توقف — مگر اینکه عملاً تهِ ویدیو باشد.
      final saved = _progress.value.of(lesson.progressKey);
      if (startAt != null && startAt > Duration.zero) {
        if (startAt < controller.value.duration - const Duration(seconds: 1)) {
          await controller.seekTo(startAt);
          _lastReported = startAt;
        }
      } else if (saved != null && saved.resumable) {
        final total = controller.value.duration;
        if (saved.position < total - const Duration(seconds: 3)) {
          await controller.seekTo(saved.position);
          _lastReported = saved.position;
        }
      }

      controller.addListener(_onTick);
      _player.attach(controller);
      if (autoPlay) await controller.play();

      if (!mounted) {
        _player.attach(null);
        await controller.dispose();
        return;
      }
      setState(() => _video = controller);
      _player.setStatus(loading: false);
    } catch (_) {
      if (!mounted) return;
      _player.setStatus(
          loading: false, error: 'پخش این ویدیو ممکن نیست. اتصالت را بررسی کن.');
    }
  }

  /// هر ۵ ثانیه محلِ توقف ذخیره می‌شود؛ نوشتنِ بیشتر فقط حافظه را می‌ساید.
  void _onTick() {
    final value = _video?.value;
    if (value == null || !value.isInitialized) return;
    if (value.duration <= Duration.zero) return;

    final atEnd =
        value.position >= value.duration - const Duration(milliseconds: 800);
    if (atEnd && !_reachedEnd) {
      _reachedEnd = true;
      _record(value.position, value.duration, seen: true);
      _startAutoNext();
      return;
    }
    if ((value.position - _lastReported).abs() < const Duration(seconds: 5)) {
      return;
    }
    _record(value.position, value.duration);
  }

  void _flushProgress() {
    final value = _video?.value;
    if (value == null || !value.isInitialized) return;
    if (value.duration <= Duration.zero) return;
    _record(value.position, value.duration);
  }

  Future<void> _record(Duration position, Duration duration,
      {bool? seen}) async {
    final lesson = _current;
    if (lesson == null) return;
    _lastReported = position;
    final next = await CourseProgressService.record(
      _courseId,
      key: lesson.progressKey,
      title: lesson.title,
      weekNumber: lesson.weekNumber,
      position: position,
      duration: duration,
      seen: seen,
    );
    if (mounted) _progress.value = next;
  }

  Future<void> _toggleSeen(CourseLesson lesson) async {
    final seen = _progress.value.isSeen(lesson.progressKey);
    final next = await CourseProgressService.setSeen(
      _courseId,
      key: lesson.progressKey,
      title: lesson.title,
      weekNumber: lesson.weekNumber,
      seen: !seen,
    );
    if (mounted) _progress.value = next;
  }

  // ==================== درسِ بعدی ====================

  void _startAutoNext() {
    final next = _neighbour(1);
    if (next == null) return;
    setState(() {
      _nextUp = next;
      _countdown = _kAutoNextSeconds;
    });
    _player.setNextUp(next.title, _countdown, total: _kAutoNextSeconds);
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (_countdown <= 1) {
        timer.cancel();
        final target = _nextUp;
        setState(() => _nextUp = null);
        if (target != null) _play(target);
        return;
      }
      setState(() => _countdown--);
      _player.setNextUp(_nextUp?.title, _countdown);
    });
  }

  void _cancelAutoNext() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (_nextUp != null) setState(() => _nextUp = null);
    if (_player.nextUpTitle != null) _player.setNextUp(null, 0);
  }

  void _openLessons() {
    showCourseLessonsSheet(
      context,
      lessons: _lessons,
      progress: _progress,
      currentKey: _currentKey,
      onPlay: _play,
      onToggleSeen: _toggleSeen,
    );
  }

  // ==================== پخش‌کننده ====================

  double _playerHeight(BuildContext context, {required bool desktop}) {
    final size = MediaQuery.of(context).size;
    final width = desktop
        ? math.min(size.width * 0.58, 820.0)
        : size.width;
    // روی نمایشگرهای کوتاه، ویدیو نباید بیشتر از نیمِ صفحه را بگیرد.
    return math.min(width * 9 / 16, size.height * 0.46);
  }

  Widget _playerStage({required double height, required bool rounded}) {
    final Widget stage = SizedBox(
      height: height,
      child: GlassVideoPlayer(
        model: _player,
        heroTag: 'mycourse_${_course.courseId}',
      ),
    );

    if (!rounded) return stage;
    return Container(
      color: AppColor.milk,
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: ContinuousRectangleBorder(
            borderRadius: AppShapes.radiusBottom(AppShapes.rLg),
          ),
        ),
        child: stage,
      ),
    );
  }

  // ==================== محتوای زیرِ پخش‌کننده ====================

  /// کارتِ «در حالِ پخش»: عنوان، زمانِ زنده و کلیدهای درسِ قبلی/بعدی.
  Widget _nowPlayingCard() {
    final lesson = _current;
    if (lesson == null) return const SizedBox.shrink();
    final previous = _neighbour(-1);
    final next = _neighbour(1);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: const ShapeDecoration(
                  color: AppColor.pitchGreenSoft,
                  shape: AppShapes.pill,
                ),
                child: Text(
                  lesson.weekTitle,
                  style: const TextStyle(
                    fontFamily: 'Estedad',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColor.pitchGreen,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'درس ${lesson.flatIndex + 1} از ${_lessons.length}',
                style: const TextStyle(
                  fontFamily: 'Estedad',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColor.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            lesson.title,
            style: const TextStyle(
              fontFamily: 'Estedad',
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w800,
              color: AppColor.ink,
            ),
          ),
          const SizedBox(height: 10),
          _livePosition(),
          if (lesson.section.layoutImage != null ||
              lesson.section.volumeImage != null) ...[
            const SizedBox(height: 12),
            LessonDrillImages(
              key: ValueKey('drill-${lesson.flatIndex}'),
              layoutImage: lesson.section.layoutImage,
              volumeImage: lesson.section.volumeImage,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _stepButton(
                  label: 'ویدیو قبلی',
                  onTap: previous == null ? null : () => _play(previous),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _stepButton(
                  label: 'ویدیو بعدی',
                  onTap: next == null ? null : () => _play(next),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// نوارِ زمانِ ویدیو که مستقیم به کنترلرِ پخش گوش می‌دهد (بدون rebuildِ صفحه).
  Widget _livePosition() {
    final video = _video;
    // پیش از آماده‌شدنِ ویدیو همان ساختار با مقدارِ صفر کشیده می‌شود، وگرنه
    // با آماده‌شدن، ارتفاعِ کارت می‌پرد.
    if (video == null || !video.value.isInitialized) {
      return _timeline(Duration.zero, Duration.zero, 0);
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: video,
      builder: (context, value, _) {
        final total = value.duration;
        final fraction = total.inMilliseconds == 0
            ? 0.0
            : (value.position.inMilliseconds / total.inMilliseconds)
                .clamp(0.0, 1.0);
        return _timeline(value.position, total, fraction);
      },
    );
  }

  Widget _timeline(Duration position, Duration total, double fraction) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: AppColor.cardMuted,
            color: AppColor.pitchGreen,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Text(
              _formatDuration(position),
              style: const TextStyle(
                fontFamily: 'Estedad',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColor.inkMuted,
              ),
            ),
            const Spacer(),
            Text(
              _formatDuration(total),
              style: const TextStyle(
                fontFamily: 'Estedad',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColor.inkMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stepButton({
    required String label,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return PressableScale(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: AppColor.cardMuted,
            shape: AppShapes.pill,
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Estedad',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColor.ink,
            ),
          ),
        ),
      ),
    );
  }

  /// کارتِ دوره: عنوان، مربی، حلقه‌ی پیشرفت و بج‌های خلاصه.
  Widget _courseCard() {
    final course = _course;
    final detail = course.courseDetail;

    return ValueListenableBuilder<CourseProgress>(
      valueListenable: _progress,
      builder: (context, progress, _) {
        final total = _lessons.length;
        final seen =
            _lessons.where((l) => progress.isSeen(l.progressKey)).length;
        final fraction = total == 0 ? 0.0 : seen / total;

        return _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.courseTitle,
                          style: const TextStyle(
                            fontFamily: 'Estedad',
                            fontSize: 16.5,
                            height: 1.5,
                            fontWeight: FontWeight.w800,
                            color: AppColor.ink,
                          ),
                        ),
                        if (course.coach.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.person_rounded,
                                  size: 14, color: AppColor.inkMuted),
                              const SizedBox(width: 4),
                              Text(
                                course.coach,
                                style: const TextStyle(
                                  fontFamily: 'Estedad',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  _progressRing(fraction, seen, total),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  PillTag(
                    label: '${detail.weekCount} هفته',
                    icon: Icons.calendar_month_rounded,
                    color: AppColor.categoryBadge,
                    dense: true,
                  ),
                  PillTag(
                    label: '$total ویدیو',
                    icon: Icons.play_circle_outline_rounded,
                    color: AppColor.pitchGreen,
                    dense: true,
                  ),
                  if (detail.courseDuration > 0)
                    PillTag(
                      label: '${detail.courseDuration} ساعت',
                      icon: Icons.schedule_rounded,
                      color: AppColor.warning,
                      dense: true,
                    ),
                  if (detail.courseDifficulty.trim().isNotEmpty)
                    PillTag(
                      label: detail.courseDifficulty,
                      icon: Icons.trending_up_rounded,
                      color: AppColor.levelExpert,
                      dense: true,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Builder(builder: (context) {
                final target = _continueTarget;
                final resumable =
                    progress.of(target?.progressKey ?? '')?.resumable ?? false;
                return GradientButton(
                  label: target == null
                      ? 'درسی برای تماشا نیست'
                      : seen == total
                          ? 'تماشای دوباره‌ی دوره'
                          : resumable
                              ? 'ادامه از ${_formatDuration(progress.of(target.progressKey)!.position)}'
                              : 'ادامه‌ی تماشا',
                  height: 48,
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: target == null ? null : () => _play(target),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _progressRing(double fraction, int seen, int total) {
    return SizedBox(
      width: 62,
      height: 62,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 62,
            height: 62,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColor.cardMuted,
                color: AppColor.pitchGreen,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '٪${(fraction * 100).round()}',
                style: const TextStyle(
                  fontFamily: 'Estedad',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColor.ink,
                ),
              ),
              Text(
                '$seen/$total',
                style: const TextStyle(
                  fontFamily: 'Estedad',
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColor.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// نوارِ افقیِ «بعدی‌ها» — دسترسیِ یک‌ضربه‌ای بدون بازکردنِ فهرست.
  Widget _upNextStrip() {
    return ValueListenableBuilder<CourseProgress>(
      valueListenable: _progress,
      builder: (context, progress, _) {
        final current = _current;
        final start = current == null ? 0 : current.flatIndex + 1;
        final upcoming = _lessons
            .skip(start)
            .where((l) => l.playable)
            .take(8)
            .toList();
        if (upcoming.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: Row(
                children: [
                  const Text(
                    'در ادامه',
                    style: TextStyle(
                      fontFamily: 'Estedad',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColor.ink,
                    ),
                  ),
                  const Spacer(),
                  PressableScale(
                    onTap: _openLessons,
                    child: const Row(
                      children: [
                        Text(
                          'همه‌ی درس‌ها',
                          style: TextStyle(
                            fontFamily: 'Estedad',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColor.pitchGreen,
                          ),
                        ),
                        // در RTL آینه می‌شود → رو به چپ
                        Icon(Icons.chevron_right_rounded,
                            size: 18, color: AppColor.pitchGreen),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: _kUpNextCardHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: upcoming.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => FadeSlideIn(
                  delay: Duration(milliseconds: 40 * i),
                  child: _upNextCard(upcoming[i], progress),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _upNextCard(CourseLesson lesson, CourseProgress progress) {
    final watched = progress.of(lesson.progressKey);
    final fraction = watched?.fraction ?? 0;

    return PressableScale(
      onTap: () => _play(lesson),
      child: SizedBox(
        width: 176,
        child: Container(
          decoration: ShapeDecoration(
            color: AppColor.card,
            shape: AppShapes.border(AppShapes.rMd),
            shadows: AppColor.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SquircleClip(
                radius: AppShapes.rMd,
                child: SizedBox(
                  height: 88,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(
                        url: lesson.section.videoThumbnail,
                        fit: BoxFit.cover,
                        fallbackAsset: 'assets/images/course_not_found.jpg',
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(color: Color(0x33000000)),
                      ),
                      const Center(
                        child: Icon(Icons.play_arrow_rounded,
                            size: 28, color: Colors.white),
                      ),
                      if (fraction > 0)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: LinearProgressIndicator(
                            value: fraction,
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                            color: watched?.seen == true
                                ? AppColor.success
                                : AppColor.pitchGreenLight,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Estedad',
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: AppColor.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lesson.weekTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Estedad',
                        fontSize: 10,
                        color: AppColor.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// معرفی دوره و پیش‌نیازها — جمع‌شونده تا صفحه شلوغ نشود.
  Widget _aboutCard() {
    final description = _course.courseDescription.trim();
    final prerequisite =
        _course.courseDetail.detail.preRequirement.trim();
    if (description.isEmpty && prerequisite.isEmpty) {
      return const SizedBox.shrink();
    }

    return _card(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 14),
          iconColor: AppColor.pitchGreen,
          collapsedIconColor: AppColor.inkMuted,
          title: const Text(
            'درباره‌ی این دوره',
            style: TextStyle(
              fontFamily: 'Estedad',
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColor.ink,
            ),
          ),
          children: [
            if (description.isNotEmpty)
              RichDescription(
                text: description,
                style: const TextStyle(fontSize: 12.5),
              ),
            if (prerequisite.isNotEmpty) ...[
              const SizedBox(height: 14),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'پیش‌نیاز',
                  style: TextStyle(
                    fontFamily: 'Estedad',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColor.ink,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              RichDescription(
                text: prerequisite,
                style: const TextStyle(fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: ShapeDecoration(
          color: AppColor.card,
          shape: AppShapes.border(AppShapes.rLg),
          shadows: AppColor.cardShadow,
        ),
        child: child,
      ),
    );
  }

  // ==================== ساخت صفحه ====================

  @override
  Widget build(BuildContext context) {
    final desktop = AppBreakpoints.isDesktop(context);

    return Scaffold(
      backgroundColor: AppColor.milk,
      extendBodyBehindAppBar: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: desktop || _booting ? null : _lessonsFab(),
      body: _booting
          ? _CourseSkeleton(
              playerHeight: _playerHeight(context, desktop: desktop),
              desktop: desktop,
            )
          : desktop
              ? _desktopLayout()
              : _mobileLayout(),
    );
  }

  Widget _lessonsFab() {
    return ValueListenableBuilder<CourseProgress>(
      valueListenable: _progress,
      builder: (context, progress, _) {
        final seen =
            _lessons.where((l) => progress.isSeen(l.progressKey)).length;
        return FadeSlideIn(
          child: PressableScale(
            onTap: _openLessons,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: ShapeDecoration(
                gradient: AppColor.greenGradient,
                shape: AppShapes.pill,
                shadows: AppColor.greenShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.playlist_play_rounded,
                      color: AppColor.onPitchGreen, size: 21),
                  const SizedBox(width: 8),
                  const Text(
                    'فهرست درس‌ها',
                    style: TextStyle(
                      fontFamily: 'Estedad',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColor.onPitchGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: AppShapes.pill,
                    ),
                    child: Text(
                      '$seen/${_lessons.length}',
                      style: const TextStyle(
                        fontFamily: 'Estedad',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColor.onPitchGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _mobileLayout() {
    final playerHeight = _playerHeight(context, desktop: false);
    final topPadding = MediaQuery.of(context).padding.top;

    return PullToRefresh(
      onRefresh: _refresh,
      edgeOffset: topPadding + playerHeight,
      child: CustomScrollView(
      controller: _scroll,
      physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          backgroundColor: Colors.black,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: playerHeight,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          flexibleSpace: Column(
            children: [
              Container(height: topPadding, color: Colors.black),
              _playerStage(height: playerHeight, rounded: true),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: FadeSlideIn(
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _nowPlayingCard(),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 70),
            child: _courseCard(),
          ),
        ),
        SliverToBoxAdapter(
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 140),
            child: _upNextStrip(),
          ),
        ),
        SliverToBoxAdapter(
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _aboutCard(),
            ),
          ),
        ),
        // جای دکمه‌ی شناورِ «فهرست درس‌ها»
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
      ),
    );
  }

  /// دسکتاپ: پخش‌کننده و محتوا در ستونِ اصلی، فهرستِ درس‌ها همیشه باز در
  /// ستونِ کناری (باتم‌شیت روی ماوس معنا ندارد).
  Widget _desktopLayout() {
    final playerHeight = _playerHeight(context, desktop: true);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics()),
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        primary: false,
                        automaticallyImplyLeading: false,
                        backgroundColor: AppColor.milk,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        toolbarHeight: playerHeight,
                        flexibleSpace: SquircleClip(
                          radius: AppShapes.rLg,
                          child: _playerStage(
                              height: playerHeight, rounded: false),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: FadeSlideIn(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: _nowPlayingCard(),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: FadeSlideIn(
                          delay: const Duration(milliseconds: 70),
                          child: _courseCard(),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: FadeSlideIn(
                          delay: const Duration(milliseconds: 140),
                          child: _aboutCard(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                SizedBox(
                  width: 400,
                  child: Container(
                    decoration: ShapeDecoration(
                      color: AppColor.card,
                      shape: AppShapes.border(AppShapes.rLg),
                      shadows: AppColor.cardShadow,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                          child: Row(
                            children: [
                              const Text(
                                'فهرست درس‌ها',
                                style: TextStyle(
                                  fontFamily: 'Estedad',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColor.ink,
                                ),
                              ),
                              const Spacer(),
                              ValueListenableBuilder<CourseProgress>(
                                valueListenable: _progress,
                                builder: (context, progress, _) {
                                  final seen = _lessons
                                      .where(
                                          (l) => progress.isSeen(l.progressKey))
                                      .length;
                                  return Text(
                                    '$seen از ${_lessons.length}',
                                    style: const TextStyle(
                                      fontFamily: 'Estedad',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.inkMuted,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: CourseLessonList(
                            lessons: _lessons,
                            progress: _progress,
                            currentKey: _currentKey,
                            onPlay: _play,
                            onToggleSeen: _toggleSeen,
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
      ),
    );
  }
}

String _formatDuration(Duration d) {
  final hours = d.inHours;
  final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '${d.inMinutes}:$seconds';
}

/// اسکلتونِ شیمرِ صفحه — دقیقاً هم‌ساختارِ چیدمانِ نهایی، تا لحظه‌ی
/// جایگزینی پرشِ لِی‌اوت دیده نشود.
class _CourseSkeleton extends StatelessWidget {
  const _CourseSkeleton({required this.playerHeight, required this.desktop});

  final double playerHeight;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: playerHeight, color: AppColor.cardMuted),
        const SizedBox(height: 22),
        _boneCard(
          children: const [
            Bone(width: 96, height: 20, radius: 999),
            SizedBox(height: 14),
            Bone(width: double.infinity, height: 15),
            SizedBox(height: 8),
            Bone(width: 180, height: 15),
            SizedBox(height: 18),
            Bone(width: double.infinity, height: 6, radius: 999),
            SizedBox(height: 20),
            Bone(width: double.infinity, height: 42, radius: 999),
          ],
        ),
        _boneCard(
          children: const [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: double.infinity, height: 16),
                      SizedBox(height: 10),
                      Bone(width: 120, height: 12),
                    ],
                  ),
                ),
                SizedBox(width: 14),
                Bone.circle(size: 62),
              ],
            ),
            SizedBox(height: 18),
            Row(
              children: [
                Bone(width: 72, height: 22, radius: 999),
                SizedBox(width: 6),
                Bone(width: 66, height: 22, radius: 999),
                SizedBox(width: 6),
                Bone(width: 58, height: 22, radius: 999),
              ],
            ),
            SizedBox(height: 18),
            Bone(width: double.infinity, height: 48, radius: 999),
          ],
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Bone(width: 90, height: 16),
        ),
        SizedBox(
          height: _kUpNextCardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, __) => const Bone(
              width: 176,
              height: _kUpNextCardHeight,
              radius: AppShapes.rMd * 1.7,
            ),
          ),
        ),
      ],
    );

    return Shimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: desktop
            ? Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: content),
                    const SizedBox(width: 20),
                    const SizedBox(
                      width: 400,
                      child: Bone(height: 620, radius: AppShapes.rLg * 1.7),
                    ),
                  ],
                ),
              )
            : content,
      ),
    );
  }

  /// کارتِ اسکلتون بدونِ پس‌زمینه‌ی سفید: شیمر با BlendMode.srcATop رنگِ
  /// هر پیکسلِ مات را عوض می‌کند، پس اگر کارت پس‌زمینه داشته باشد استخوان‌ها
  /// در آن حل می‌شوند و اسکلتون یک بلوکِ یک‌دستِ خاکستری دیده می‌شود.
  Widget _boneCard({required List<Widget> children}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}
