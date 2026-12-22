import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';

/// شعار المنصة المؤقت كما في لوحة الشاشات.
class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: EduColors.primary, borderRadius: BorderRadius.circular(14)),
          child: const Text('م', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: EduFont.bold)),
        ),
      );
}

/// زر اللغة الأخرى، باسمها بلغتها؛ يبدّل الاتجاه فورًا دون إعادة تشغيل.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final next = scope.settings.locale.languageCode == 'ar' ? const Locale('en') : const Locale('ar');
    return Tooltip(
      message: l.langSwitchLabel,
      child: TextButton(
        key: const Key('language-switch'),
        style: TextButton.styleFrom(foregroundColor: EduColors.text),
        onPressed: () => scope.changeLocale(next),
        child: Text(l.langSwitch),
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(EduSpace.md),
          decoration: BoxDecoration(color: EduColors.dangerSoft, borderRadius: BorderRadius.circular(EduRadius.md)),
          child: Text(message, style: const TextStyle(color: EduColors.danger, fontSize: EduFont.md)),
        ),
      );
}

/// حقل بعنوان فوقه كما في لوحة الشاشات؛ العنوان نفسه اسم الحقل لقارئ الشاشة.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(label, style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted)),
          ),
          const SizedBox(height: EduSpace.sm),
          child,
        ],
      );
}

/// النص المكتوب باتجاه ثابت من اليسار (رقم الجوال) داخل جملة عربية.
String ltr(String text) => '\u2066$text\u2069';
