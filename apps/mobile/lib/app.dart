import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'screens/phone_screen.dart';
import 'screens/shell.dart';
import 'state/scope.dart';
import 'state/session.dart';
import 'state/settings.dart';
import 'theme/theme.dart';

class GuardianApp extends StatelessWidget {
  const GuardianApp({super.key, required this.settings, required this.session});

  final Settings settings;
  final Session session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([settings, session]),
        builder: (context, _) => AppScope(
          settings: settings,
          session: session,
          child: MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appName,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            // تغيير اللغة يعيد بناء التطبيق بلغته واتجاهه فورًا
            locale: settings.locale,
            supportedLocales: Settings.supportedLocales,
            localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
            // تبديل الجلسة يبدّل الشاشة الأولى؛ المفتاح يبدأ الرئيسية من جديد مع كل دخول
            home: session.signedIn ? const Shell(key: ValueKey('shell')) : const PhoneScreen(key: ValueKey('phone')),
          ),
        ),
      );
}
