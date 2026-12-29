// lib/views/widgets/pull_to_refresh.dart
//
// «کشیدن به پایین برای تازه‌سازی»، یکسان در همه‌ی صفحه‌هایی که از سرور داده
// می‌گیرند. عکس‌های لودنشده هم با همان کشیدن دوباره گرفته می‌شوند.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/views/widgets/app_network_image.dart';

class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
  });

  /// درخواستِ تازه، بدونِ کش. نتیجه‌ی false یعنی نشد: داده‌ی قبلی می‌ماند و
  /// به کاربر گفته می‌شود.
  final Future<Object?> Function() onRefresh;

  /// باید اسکرول‌پذیر باشد؛ برای پیام‌های کوتاه از [fill] استفاده کن.
  final Widget child;
  final double edgeOffset;

  /// سرور گاهی اصلاً جواب نمی‌دهد؛ حلقه نباید تا ابد بچرخد.
  static const Duration _timeout = Duration(seconds: 30);

  /// پیامِ خطا/خالی را به اندازه‌ی کلِ صفحه اسکرول‌پذیر می‌کند، وگرنه چیزی
  /// برای کشیدن نیست. اینجا کشیدن با ماوس هم کار می‌کند.
  static Widget fill(Widget child) => LayoutBuilder(
        builder: (context, box) => ScrollConfiguration(
          behavior: ScrollConfiguration.of(context)
              .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Center(child: child),
            ),
          ),
        ),
      );

  Future<void> _run(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    AppNetworkImage.retryFailed();
    bool ok;
    try {
      ok = await onRefresh().timeout(_timeout) != false;
    } catch (_) {
      ok = false;
    }
    if (ok || messenger == null || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text(
            'تازه‌سازی انجام نشد. اینترنت را بررسی کنید و دوباره صفحه را پایین بکشید.',
            style: TextStyle(fontFamily: 'Estedad')),
      ));
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: AppColor.pitchGreen,
        backgroundColor: AppColor.card,
        edgeOffset: edgeOffset,
        onRefresh: () => _run(context),
        child: child,
      );
}

/// پیامِ خطای یک صفحه با دکمه‌ی تلاش دوباره.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView(
      {super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 44, color: AppColor.lineStrong),
            const SizedBox(height: 14),
            Text(message.replaceFirst('Exception: ', ''),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Estedad',
                    fontSize: 14,
                    color: AppColor.onSurfaceVariant)),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.pitchGreen,
                  foregroundColor: Colors.white,
                  shape: AppShapes.pill),
              child: const Text('تلاش مجدد',
                  style: TextStyle(
                      fontFamily: 'Estedad', fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}
