import 'package:edu_core_api/api.dart' as core;
import 'package:edu_sis_api/api.dart' as sis;
import 'package:flutter/widgets.dart';

import 'session.dart';
import 'settings.dart';

/// يتيح الإعدادات والجلسة لكل الشاشات؛ يعيد بناء من يعتمد عليه عند أي تغيير فيهما.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.settings, required this.session, required super.child});

  final Settings settings;
  final Session session;

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// تبديل اللغة فورًا، ومزامنتها مع الحساب إن كان ولي الأمر داخلًا.
  Future<void> changeLocale(Locale locale) async {
    await settings.setLocale(locale);
    await session.syncLocale().catchError((_) {});
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => true;
}

String localizedText(core.LocalizedText text, Locale locale) => _pick(text.ar, text.en, locale);

String localizedSisText(sis.LocalizedText text, Locale locale) => _pick(text.ar, text.en, locale);

String _pick(String? ar, String? en, Locale locale) =>
    (locale.languageCode == 'en' ? (en ?? ar) : (ar ?? en)) ?? '';
