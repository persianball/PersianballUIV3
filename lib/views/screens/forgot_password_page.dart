// lib/views/screens/forgot_password_page.dart
import 'package:flutter/material.dart';
import 'package:persian_ball/constant/app_breakpoints.dart';
import 'package:persian_ball/constant/app_shapes.dart';
import 'package:persian_ball/constant/app_color.dart';
import 'package:persian_ball/services/account_service.dart';
import 'package:persian_ball/utils/digits.dart';
import 'package:persian_ball/views/widgets/page_container.dart';
import 'package:persian_ball/views/widgets/auth_background.dart';

enum _Step { destination, code, password }

/// بازیابی رمز عبور در سه مرحله: ارسال کد، تأیید کد و ثبت رمز جدید.
///
/// تأییدِ کد جدا از ثبتِ رمز است تا اگر سرور رمز را نپذیرفت، کدِ مصرف‌شده
/// دوباره فرستاده نشود.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.service});

  /// برای تست
  final AccountService? service;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _destCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  late final _service = widget.service ?? AccountService();
  _Step _step = _Step.destination;
  bool _busy = false;

  @override
  void dispose() {
    _destCtrl.dispose();
    _codeCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(m, style: const TextStyle(fontFamily: 'Estedad'))),
      );

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await switch (_step) {
      _Step.destination => _service.requestPasswordReset(_destCtrl.text),
      _Step.code => _service.verifyResetCode(
          destination: _destCtrl.text, code: _codeCtrl.text),
      _Step.password => _service.setNewPassword(
          destination: _destCtrl.text, newPassword: _passCtrl.text),
    };
    if (!mounted) return;
    final finished = r.success && _step == _Step.password;
    setState(() {
      _busy = false;
      if (r.success && !finished) _step = _Step.values[_step.index + 1];
    });
    _snack(r.message);
    if (finished) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AuthBackground(
        child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColor.onSurface,
          elevation: 0,
          title: const Text('بازیابی رمز عبور',
              style: TextStyle(fontFamily: 'Estedad', fontSize: 16, color: AppColor.onSurface)),
        ),
        body: _buildBody(context),
      ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    // دسکتاپ: فرم به شکل کارت برجسته‌ی وسط‌چین
    if (AppBreakpoints.isDesktop(context)) {
      return _buildDesktopCard(context);
    }
    return PageContainer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: _formChildren(context),
        ),
      ),
    );
  }

  /// کارت فرم در دسکتاپ: عرض حداکثر ۴۸۰، فاصله‌ی بالای حدود ۹٪ ارتفاع نما
  Widget _buildDesktopCard(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final topSpace = constraints.maxHeight * 0.09;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, topSpace, 24, 48),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: ShapeDecoration(
                  color: AppColor.card,
                  shape: AppShapes.border(AppShapes.rXl),
                  shadows: AppColor.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: _formChildren(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _formChildren(BuildContext context) {
    return [
                Text(
                  switch (_step) {
                    _Step.destination =>
                      'ایمیل یا شماره موبایل حساب خود را وارد کنید تا کد بازیابی ارسال شود',
                    _Step.code => 'کد ارسال‌شده را وارد کنید',
                    _Step.password => 'رمز جدید خود را وارد کنید',
                  },
                  style: TextStyle(
                      fontFamily: 'Estedad',
                      fontSize: 13,
                      height: 1.8,
                      color: AppColor.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _destCtrl,
                  enabled: !_busy && _step == _Step.destination,
                  style: const TextStyle(fontFamily: 'Estedad', color: AppColor.onSurface),
                  decoration: InputDecoration(
                    labelText: 'ایمیل یا شماره موبایل',
                    labelStyle: const TextStyle(
                        fontFamily: 'Estedad', fontSize: 13, color: AppColor.onSurfaceVariant),
                    filled: true,
                    fillColor: AppColor.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: AppShapes.radius(AppShapes.rMd),
                      borderSide: BorderSide(color: AppColor.outlineVariantDark),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppShapes.radius(AppShapes.rMd),
                      borderSide: BorderSide(color: AppColor.outlineVariantDark),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppShapes.radius(AppShapes.rMd),
                      borderSide: BorderSide(color: AppColor.goldEnd, width: 2),
                    ),
                  ),
                ),
                if (_step != _Step.destination) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _codeCtrl,
                    enabled: !_busy && _step == _Step.code,
                    inputFormatters: const [EnglishDigitsFormatter()],
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontFamily: 'Estedad', color: AppColor.onSurface),
                    decoration: InputDecoration(
                      labelText: 'کد بازیابی',
                      labelStyle: const TextStyle(
                          fontFamily: 'Estedad', fontSize: 13, color: AppColor.onSurfaceVariant),
                      filled: true,
                      fillColor: AppColor.surfaceContainer,
                      border: OutlineInputBorder(
                        borderRadius: AppShapes.radius(AppShapes.rMd),
                        borderSide: BorderSide(color: AppColor.outlineVariantDark),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppShapes.radius(AppShapes.rMd),
                        borderSide: BorderSide(color: AppColor.outlineVariantDark),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppShapes.radius(AppShapes.rMd),
                        borderSide: BorderSide(color: AppColor.goldEnd, width: 2),
                      ),
                    ),
                  ),
                ],
                if (_step == _Step.password) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    style: const TextStyle(fontFamily: 'Estedad', color: AppColor.onSurface),
                    decoration: InputDecoration(
                      labelText: 'رمز جدید',
                      labelStyle: const TextStyle(
                          fontFamily: 'Estedad', fontSize: 13, color: AppColor.onSurfaceVariant),
                      filled: true,
                      fillColor: AppColor.surfaceContainer,
                      border: OutlineInputBorder(
                        borderRadius: AppShapes.radius(AppShapes.rMd),
                        borderSide: BorderSide(color: AppColor.outlineVariantDark),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppShapes.radius(AppShapes.rMd),
                        borderSide: BorderSide(color: AppColor.outlineVariantDark),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppShapes.radius(AppShapes.rMd),
                        borderSide: BorderSide(color: AppColor.goldEnd, width: 2),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.goldEnd,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: AppShapes.pill,
                    ),
                    child: Text(
                        switch (_step) {
                          _Step.destination => 'ارسال کد بازیابی',
                          _Step.code => 'تأیید کد',
                          _Step.password => 'ثبت رمز جدید',
                        },
                        style: const TextStyle(
                            fontFamily: 'Estedad', color: AppColor.onGold)),
                  ),
                ),
    ];
  }
}
