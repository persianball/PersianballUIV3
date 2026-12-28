import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/utils/video_thumbnail.dart';
import 'package:persian_ball/views/widgets/full_picture.dart';
import 'package:persian_ball/views/widgets/inline_video_player.dart';

/// باکسِ «ویدیوی معرفی»: ویدیوی کلِ محصول، دوره یا مسیر.
///
/// تا کاربر پخش را نزند فقط کاور دیده می‌شود و خودِ ویدیو لود نمی‌شود.
class IntroVideo extends StatefulWidget {
  const IntroVideo({
    super.key,
    required this.title,
    required this.videoUrl,
    this.posterUrl,
  });

  final String title;

  final String videoUrl;
  final String? posterUrl;

  @override
  State<IntroVideo> createState() => _IntroVideoState();
}

class _IntroVideoState extends State<IntroVideo> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: AppColor.card,
        shape: AppShapes.border(AppShapes.rLg),
        shadows: AppColor.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_display_outlined,
                  size: 20, color: AppColor.pitchGreen),
              const SizedBox(width: 8),
              Text(
                widget.title,
                style: const TextStyle(
                  fontFamily: 'Estedad',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColor.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            // در دسکتاپ ۱۶:۹ به عرضِ کاملِ پوسته بیش از یک صفحه بلند می‌شود
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _playing
                    ? InlineVideoPlayer(
                        videoUrl: widget.videoUrl, looping: false)
                    : _poster(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _poster() {
    // کاورِ آپلودشده گاهی روی سرور نیست؛ آروان کنارِ خودِ ویدیو هم یکی دارد
    final posters = [
      if (widget.posterUrl != null) widget.posterUrl!,
      ...videoThumbnailCandidates(widget.videoUrl),
    ];
    return Semantics(
      button: true,
      label: 'پخش ${widget.title}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => setState(() => _playing = true),
          child: SquircleClip(
            radius: AppShapes.rMd,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FullPicture(
                  url: posters.firstOrNull ?? '',
                  fallbackUrls: posters.skip(1).toList(),
                ),
                const ColoredBox(color: Color(0x33000000)),
                const Center(
                  child: Icon(Icons.play_circle_fill_rounded,
                      size: 64, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
