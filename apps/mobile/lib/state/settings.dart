import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// إعدادات الجهاز: اللغة وعنوان الخادم. تُحفظ محليًا، ولا تحتاج دخولًا.
class Settings extends ChangeNotifier {
  Settings._(this._prefs, this._locale, this._server);

  static const supportedLocales = [Locale('ar'), Locale('en')];
  static const _localeKey = 'edu.locale';
  static const _serverKey = 'edu.server';

  /// في المتصفح يخدم التطبيقَ والواجهتين nginx نفسه؛ على الجهاز يُعطى العنوان عند البناء أو من الإعدادات.
  static String get defaultServer => kIsWeb
      ? Uri.base.origin
      : const String.fromEnvironment('EDU_SERVER', defaultValue: 'http://10.0.2.2:8080');

  final SharedPreferences _prefs;
  Locale _locale;
  String _server;

  Locale get locale => _locale;
  String get server => _server;

  static Future<Settings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_localeKey);
    final device = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final locale = Locale(saved ?? (device == 'en' ? 'en' : 'ar'));
    final server = kIsWeb ? defaultServer : (prefs.getString(_serverKey) ?? defaultServer);
    return Settings._(prefs, locale, server);
  }

  Future<void> setLocale(Locale locale) async {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    await _prefs.setString(_localeKey, locale.languageCode);
  }

  /// يعيد null إن لم يكن العنوان http(s) صالحًا.
  static String? normalizeServer(String input) {
    final uri = Uri.tryParse(input.trim());
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) return null;
    return uri.replace(path: '', query: null, fragment: null).toString().replaceAll(RegExp(r'[/?#]+$'), '');
  }

  Future<bool> setServer(String input) async {
    final server = normalizeServer(input);
    if (server == null) return false;
    _server = server;
    notifyListeners();
    await _prefs.setString(_serverKey, server);
    return true;
  }
}
