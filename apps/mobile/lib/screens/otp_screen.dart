import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/phone.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/otp_input.dart';
import 'auth_layout.dart';

/// الخطوة الثانية: رمز التحقق من الرسالة النصية، كما في لوحة الشاشات.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone});

  static const resendAfter = Duration(seconds: 60);

  final String phone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  Timer? _timer;
  late DateTime _resendAt;
  String? _error;
  String? _notice;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _resendAt = DateTime.now().add(OtpScreen.resendAfter);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!DateTime.now().isBefore(_resendAt)) timer.cancel();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await scope.session.signIn(widget.phone, _code.text);
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(l, e);
        _code.clear();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    try {
      await AppScope.of(context).session.requestOtp(widget.phone);
      if (!mounted) return;
      setState(() {
        _error = null;
        _notice = l.otpResent;
        _code.clear();
        _startCountdown();
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorText(l, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = _resendAt.difference(DateTime.now());
    final seconds = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
    final ready = _code.text.length == OtpInput.length;
    return AuthLayout(
      action: FilledButton(
        key: const Key('confirm-code'),
        onPressed: ready && !_busy ? _confirm : null,
        child: Text(l.guardianOtpConfirm),
      ),
      footer: Text(
        l.guardianOtpFooter,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted, height: 1.7),
      ),
      children: [
        AuthTitle(title: l.guardianOtpTitle, hint: l.guardianOtpHint(ltr(maskPhone(widget.phone)))),
        const SizedBox(height: 28),
        LabeledField(
          label: l.otpLabel,
          child: OtpInput(controller: _code, label: l.otpLabel, onChanged: (_) => setState(() => _error = null)),
        ),
        const SizedBox(height: EduSpace.xl),
        // يلتف بدل أن يفيض مع الخط الكبير في إعدادات الجهاز
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (seconds > 0)
              Text(
                l.otpResendIn('${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'),
                style: const TextStyle(fontSize: EduFont.md, color: EduColors.textMuted),
              )
            else
              TextButton(onPressed: _resend, child: Text(l.otpResend)),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.guardianOtpChange)),
          ],
        ),
        if (_notice != null)
          Text(
            _notice!,
            style: const TextStyle(fontSize: EduFont.md, color: EduColors.success),
          ),
        if (_error != null) ...[const SizedBox(height: EduSpace.md), ErrorBanner(_error!)],
      ],
    );
  }
}
