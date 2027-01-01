import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'screens/phone_screen.dart';
import 'screens/shell.dart';
import 'state/notices.dart';
import 'state/scope.dart';
import 'state/session.dart';
import 'state/settings.dart';
import 'theme/theme.dart';

class GuardianApp extends StatefulWidget {
  const GuardianApp({super.key, required this.settings, required this.session, required this.notices});

  final Settings settings;
  final Session session;
  final Notices notices;

  @override
  State<GuardianApp> createState() => _GuardianAppState();
}

class _GuardianAppState extends State<GuardianApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_closePages);
  }

  @override
  void dispose() {
    widget.session.removeListener(_closePages);
    super.dispose();
  }

  int _switches = 0;

  /// من خرج أو انتهت جلسته يرى شاشة الدخول، ومن انتقل إلى مدرسة أخرى يرى رئيسيتها: لا صفحة مفتوحة فوقها.
  void _closePages() {
    if (widget.session.signedIn && widget.session.switches == _switches) return;
    _switches = widget.session.switches;
    _navigator.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.settings, widget.session]),
    builder: (context, _) => AppScope(
      settings: widget.settings,
      session: widget.session,
      notices: widget.notices,
      child: MaterialApp(
        navigatorKey: _navigator,
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // تغيير اللغة يعيد بناء التطبيق بلغته واتجاهه فورًا
        locale: widget.settings.locale,
        supportedLocales: Settings.supportedLocales,
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        // تبديل الجلسة يبدّل الشاشة الأولى؛ المفتاح يبدأ الرئيسية من جديد مع كل دخول وكل مدرسة
        home: widget.session.signedIn
            ? Shell(key: ValueKey('shell-${widget.session.switches}'))
            : const PhoneScreen(key: ValueKey('phone')),
      ),
    ),
  );
}
