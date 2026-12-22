import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/phone.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'auth_layout.dart';
import 'otp_screen.dart';

/// الخطوة الأولى: رقم الجوال المسجل لدى المدرسة؛ بلا كلمة مرور.
class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _phone = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final phone = normalizeSaudiMobile(_phone.text);
    if (phone == null) {
      setState(() => _error = l.guardianPhoneInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).session.requestOtp(phone);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OtpScreen(phone: phone)));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AuthLayout(
      action: FilledButton(
        key: const Key('send-code'),
        onPressed: _busy ? null : _send,
        child: _busy ? const _Spinner() : Text(l.guardianPhoneSend),
      ),
      children: [
        AuthTitle(title: l.guardianPhoneTitle, hint: l.guardianPhoneHint),
        const SizedBox(height: 28),
        LabeledField(
          label: l.guardianPhoneLabel,
          child: Semantics(
            label: l.guardianPhoneLabel,
            child: TextField(
              key: const Key('phone-field'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              textAlign: Directionality.of(context) == TextDirection.rtl ? TextAlign.right : TextAlign.left,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              style: const TextStyle(fontSize: EduFont.lg),
              decoration: const InputDecoration(hintText: '05XXXXXXXX'),
            ),
          ),
        ),
        if (_error != null) ...[const SizedBox(height: EduSpace.lg), ErrorBanner(_error!)],
      ],
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white));
}
