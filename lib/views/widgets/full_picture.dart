import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';

/// نسخه‌ی کوچکِ عکس؛ برای پس‌زمینه‌ی محو و اندازه‌گیریِ نسبت کافی است.
ImageProvider pictureThumb(String url) =>
    ResizeImage(CachedNetworkImageProvider(url), width: 240);

/// نسخه‌ی محوِ عکس که فقط یک‌بار ساخته می‌شود و در کشِ تصویر می‌ماند.
///
/// محوِ زنده (ImageFiltered) روی اندروید و iOS در هر فریمِ اسکرول برای هر
/// کارت از نو حساب می‌شد و اسکرول را تکه‌تکه می‌کرد. این یکی موقعِ اسکرول
/// فقط یک تصویرِ آماده است.
@immutable
class BlurredPicture extends ImageProvider<BlurredPicture> {
  const BlurredPicture(this.url);

  final String url;

  @override
  Future<BlurredPicture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<BlurredPicture>(this);

  @override
  ImageStreamCompleter loadImage(
          BlurredPicture key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_blur(key));

  static Future<ImageInfo> _blur(BlurredPicture key) {
    final done = Completer<ImageInfo>();
    // کوچک دیکود می‌شود؛ بزرگ‌شدنِ دوباره‌اش خودش بخشی از محو است
    final stream =
        ResizeImage(CachedNetworkImageProvider(key.url), width: 64)
            .resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) async {
      stream.removeListener(listener);
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImage(
        info.image,
        Offset.zero,
        // clamp: لبه‌ها شفاف و سفیدگون نشوند
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
              sigmaX: 4, sigmaY: 4, tileMode: TileMode.clamp),
      );
      final picture = recorder.endRecording();
      try {
        done.complete(ImageInfo(
            image:
                await picture.toImage(info.image.width, info.image.height)));
      } catch (e, s) {
        done.completeError(e, s);
      } finally {
        picture.dispose();
        info.dispose();
      }
    }, onError: (e, s) {
      stream.removeListener(listener);
      // وگرنه کلید در کش می‌ماند و دیگر هیچ‌وقت دوباره گرفته نمی‌شود
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      done.completeError(e, s);
    });
    stream.addListener(listener);
    return done.future;
  }

  @override
  bool operator ==(Object other) =>
      other is BlurredPicture && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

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
          Image(
            image: BlurredPicture(url),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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
