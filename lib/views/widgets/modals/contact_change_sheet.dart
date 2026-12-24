// lib/views/widgets/modals/contact_change_sheet.dart
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/services/contact_change_service.dart';
import 'package:persian_ball/utils/api_error.dart';
import 'package:persian_ball/utils/digits.dart';
import 'package:persian_ball/views/widgets/app_buttons.dart';

/// شیتِ تغییرِ موبایل یا ایمیل: مقدارِ تازه و رمز ← کدِ تأیید.
///
/// مقدارِ تازه‌ی تأییدشده را برمی‌گرداند، یا null اگر کاربر منصرف شد.
Future<String?> showContactChangeSheet(
  BuildContext context, {
  required ContactKind kind,
  ContactChangeService? service,
}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.milk,
      shape: AppShapes.borderTop(AppShapes.rXl),
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (_) => ContactChangeSheet(
          kind: kind, service: service ?? ContactChangeService()),
    );

class ContactChangeSheet extends StatefulWidget {
  const ContactChangeSheet(
      {super.key, required this.kind, required this.service});

  final ContactKind kind;
  final ContactChangeService service;

  @override
  State<ContactChangeSheet> createState() => _ContactChangeSheetState();
}

class _ContactChangeSheetState extends State<ContactChangeSheet> {
  final _value = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  ContactKind get _kind => widget.kind;

  @override
  void dispose() {
    _value.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  void _sendCode() {
    final problem = _kind.validate(_value.text) ??
        (_password.text.isEmpty ? 'رمزِ فعلیِ حساب را وارد کن' : null);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    _run(() async {
      await widget.service.requestCode(_kind, _value.text, _password.text);
      _codeSent = true;
    });
  }

  void _confirm() {
    if (normalizeCode(_code.text).length < 4) {
      setState(() => _error = 'کد را کامل وارد کن');
      return;
    }
    _run(() async {
      await widget.service.confirm(_kind, _value.text, _code.text);
      if (mounted) Navigator.of(context).pop(_kind.normalize(_value.text));
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = _kind.normalize(_value.text);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('تغییرِ ${_kind.label}',
                style: const TextStyle(
                    fontFamily: 'Estedad',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColor.ink)),
            const SizedBox(height: 6),
            Text(
              _codeSent
                  ? 'کدی که به \u2068$value\u2069 فرستادیم را وارد کن.'
                  : 'یک کدِ تأیید به ${_kind.label}ِ تازه می‌فرستیم. تا کد را نزنی چیزی عوض نمی‌شود.',
              style: const TextStyle(
                  fontFamily: 'Estedad',
                  fontSize: 12.5,
                  height: 1.7,
                  color: AppColor.inkMuted),
            ),
            const SizedBox(height: 16),
            if (!_codeSent) ...[
              _field(
                _value,
                '${_kind.label}ِ جدید',
                type: _kind == ContactKind.mobile
                    ? TextInputType.phone
                    : TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _field(_password, 'رمزِ فعلیِ حساب', obscure: true),
            ] else
              _field(_code, 'کدِ تأیید', type: TextInputType.number),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  style: const TextStyle(
                      fontFamily: 'Estedad',
                      fontSize: 12.5,
                      height: 1.6,
                      fontWeight: FontWeight.w600,
                      color: AppColor.danger)),
            ],
            const SizedBox(height: 16),
            GradientButton(
              label: _busy
                  ? 'کمی صبر کن…'
                  : (_codeSent ? 'تأیید و ثبت' : 'فرستادنِ کد'),
              height: 48,
              enabled: !_busy,
              onPressed: _busy ? null : (_codeSent ? _confirm : _sendCode),
            ),
            if (_codeSent)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _codeSent = false;
                          _error = null;
                          _code.clear();
                        }),
                child: Text('کد نیامد یا ${_kind.label} اشتباه است؟',
                    style: const TextStyle(
                        fontFamily: 'Estedad',
                        fontSize: 12.5,
                        color: AppColor.pitchGreen)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
          {TextInputType? type, bool obscure = false}) =>
      TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: type,
        textDirection: TextDirection.ltr,
        autocorrect: false,
        enableSuggestions: false,
        inputFormatters: obscure ? null : const [EnglishDigitsFormatter()],
        style: const TextStyle(fontFamily: 'Estedad', color: AppColor.ink),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
              fontFamily: 'Estedad', color: AppColor.inkMuted),
          filled: true,
          fillColor: AppColor.card,
          border: OutlineInputBorder(
              borderRadius: AppShapes.radius(AppShapes.rMd),
              borderSide: const BorderSide(color: AppColor.line)),
          enabledBorder: OutlineInputBorder(
              borderRadius: AppShapes.radius(AppShapes.rMd),
              borderSide: const BorderSide(color: AppColor.line)),
          focusedBorder: OutlineInputBorder(
              borderRadius: AppShapes.radius(AppShapes.rMd),
              borderSide:
                  const BorderSide(color: AppColor.pitchGreen, width: 2)),
        ),
      );
}
