// lib/views/widgets/near_viewport.dart
import 'package:flutter/material.dart';

/// [child] را فقط وقتی می‌سازد که جایش به دیدِ کاربر نزدیک شود و بعد نگهش
/// می‌دارد؛ تا آن موقع [placeholder] دیده می‌شود.
///
/// برای عکس‌های سنگین در صفحه‌ای که همه‌ی ردیف‌هایش یک‌جا ساخته می‌شوند
/// (کاورِ ویدیوها ۲ تا ۳ مگابایت است و دوره‌ی جامع بیست هفته دارد).
class NearViewport extends StatefulWidget {
  const NearViewport({
    super.key,
    required this.child,
    required this.placeholder,
    this.recheck,
    this.margin = 200,
  });

  final Widget child;
  final Widget placeholder;

  /// خبرِ جابه‌جایی‌هایی که اسکرول نیستند (مثلاً جمع‌شدنِ یک هفته)
  final Listenable? recheck;

  /// چند پیکسل مانده به دید، ساختن شروع شود
  final double margin;

  @override
  State<NearViewport> createState() => _NearViewportState();
}

class _NearViewportState extends State<NearViewport> {
  Listenable? _source;
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown) return;
    _source?.removeListener(_check);
    _source = Listenable.merge(
        [Scrollable.maybeOf(context)?.position, widget.recheck])
      ..addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_shown || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;
    if (top > screen + widget.margin ||
        top + box.size.height < -widget.margin) {
      return;
    }
    _source?.removeListener(_check);
    _source = null;
    setState(() => _shown = true);
  }

  @override
  void dispose() {
    _source?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _shown ? widget.child : widget.placeholder;
}
