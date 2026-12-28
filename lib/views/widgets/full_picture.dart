import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';

/// نسخه‌ی کوچکِ عکس؛ برای پس‌زمینه‌ی محو و اندازه‌گیریِ نسبت کافی است.
ImageProvider pictureThumb(String url) =>
    ResizeImage(CachedNetworkImageProvider(url), width: 240);

/// عکسی که با هر نسبتی کامل دیده می‌شود.
///
/// عکس‌های ادمین اندازه‌ی یکسان ندارند. اگر نسبتِ کادر با عکس یکی نباشد،
/// جای خالیِ کنارش با محوِ همان عکس پر می‌شود، نه با بریدنِ عکس. اگر عکسی
/// نبود یا لود نشد، [fallbackAsset] کلِ کادر را پر می‌کند.
class FullPicture extends StatelessWidget {
  const FullPicture({
    super.key,
    required this.url,
    this.fallbackUrls = const [],
    this.fallbackAsset = 'assets/images/placeholder.jpg',
    this.fallback,
  });

  final String url;

  /// اگر [url] لود نشد به ترتیب امتحان می‌شوند
  final List<String> fallbackUrls;
  final String fallbackAsset;

  /// اگر باشد به‌جای [fallbackAsset] می‌آید
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url.isNotEmpty)
          ClipRect(
            child: RepaintBoundary(
              // لبه‌ی محو شفاف می‌شود و به سفیدی می‌زند؛ با بزرگ‌نمایی آن لبه
              // بیرونِ کادر می‌افتد.
              child: Transform.scale(
                scale: 1.6,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Image(
                    image: pictureThumb(url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        AppNetworkImage(
          url: url,
          fallbackUrls: fallbackUrls,
          fit: BoxFit.contain,
          fallbackFit: BoxFit.cover,
          fallbackAsset: fallbackAsset,
          fallback: fallback,
        ),
      ],
    );
  }
}
