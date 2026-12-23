import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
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
      child: const Text(
        'م',
        style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: EduFont.bold),
      ),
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
      child: Text(
        message,
        style: const TextStyle(color: EduColors.danger, fontSize: EduFont.md),
      ),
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
        child: Text(
          label,
          style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
        ),
      ),
      const SizedBox(height: EduSpace.sm),
      child,
    ],
  );
}

/// النص المكتوب باتجاه ثابت من اليسار (رقم الجوال) داخل جملة عربية.
String ltr(String text) => '\u2066$text\u2069';

/// بطاقة بيضاء بحد خفيف، وتُضغط إن كان لها فعل.
class EduCard extends StatelessWidget {
  const EduCard({super.key, required this.child, this.onTap, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Material(
    color: EduColors.surface,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: EduColors.border),
      borderRadius: BorderRadius.circular(EduRadius.lg),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding ?? const EdgeInsets.symmetric(horizontal: 14, vertical: EduSpace.md),
        child: child,
      ),
    ),
  );
}

/// يحمّل ويعرض: مؤشر، ثم المحتوى مع السحب للتحديث، أو الخطأ وزر إعادة المحاولة.
class LoadView<T extends Object> extends StatefulWidget {
  const LoadView({super.key, required this.load, required this.builder, this.refreshOnResume = false, this.refreshOn});
  final Future<T> Function() load;

  /// يُحدَّث حين يعود ولي الأمر إلى التطبيق، كمن وصله إشعار ففتحه. وإن تعذّر بقي ما كان معروضًا.
  final bool refreshOnResume;

  /// ما يدل على جديد، كإشعار وصل والشاشة معروضة.
  final Listenable? refreshOn;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T extends Object> extends State<LoadView<T>> {
  Future<T>? _data;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (widget.refreshOnResume) _lifecycle = AppLifecycleListener(onResume: _refreshQuietly);
    widget.refreshOn?.addListener(_refreshQuietly);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    widget.refreshOn?.removeListener(_refreshQuietly);
    super.dispose();
  }

  Future<void> _refreshQuietly() async {
    try {
      final data = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = Future.value(data);
      });
    } on Exception catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= widget.load();
  }

  Future<void> _reload() async {
    final next = widget.load();
    setState(() {
      _data = next; // بقوسين: setState ترفض أن تُرجع Future
    });
    await next.then((_) {}, onError: (_) {}); // الخطأ يعرضه FutureBuilder
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<T>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(EduSpace.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorBanner(errorText(l, snapshot.error!)),
                  const SizedBox(height: EduSpace.lg),
                  OutlinedButton(onPressed: _reload, child: Text(l.actionRetry)),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return RefreshIndicator(onRefresh: _reload, child: widget.builder(context, snapshot.data!));
      },
    );
  }
}
