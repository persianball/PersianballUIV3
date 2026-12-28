import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';
import 'package:persian_ball/views/widgets/inline_video_player.dart';

/// باکسِ «ویدیوی معرفی»: ویدیوی کلِ محصول، جدا از آلبومِ هر رنگ.
///
/// تا کاربر پخش را نزند فقط کاور دیده می‌شود و خودِ ویدیو لود نمی‌شود.
class ProductIntroVideo extends StatefulWidget {
  const ProductIntroVideo({super.key, required this.videoUrl, this.posterUrl});

  final String videoUrl;
  final String? posterUrl;

  @override
  State<ProductIntroVideo> createState() => _ProductIntroVideoState();
}

class _ProductIntroVideoState extends State<ProductIntroVideo> {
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
          const Row(
            children: [
              Icon(Icons.smart_display_outlined,
                  size: 20, color: AppColor.pitchGreen),
              SizedBox(width: 8),
              Text(
                'ویدیوی معرفی محصول',
                style: TextStyle(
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
    return Semantics(
      button: true,
      label: 'پخش ویدیوی معرفی محصول',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => setState(() => _playing = true),
          child: SquircleClip(
            radius: AppShapes.rMd,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppNetworkImage(url: widget.posterUrl),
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
