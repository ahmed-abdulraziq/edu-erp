import 'dart:async';
import 'dart:convert';

import 'package:edu_core_api/api.dart' as core;
import 'package:edu_sis_api/api.dart' as sis;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'errors.dart';
import 'settings.dart';

/// حفظ رمز التجديد وحده: رمز الوصول قصير العمر ويبقى في الذاكرة.
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String? refreshToken);
}

class SecureTokenStore implements TokenStore {
  static const _key = 'edu.guardian.refresh';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? refreshToken) =>
      refreshToken == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: refreshToken);
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.value]);
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? refreshToken) async => value = refreshToken;
}

/// جلسة ولي الأمر: الدخول برمز OTP، وتجديد رمز الوصول قبل انتهائه، وعميلا الواجهتين المولّدان.
class Session extends ChangeNotifier {
  Session(this.settings, this._store, {http.Client? client}) : _client = client;

  static const clientId = 'guardian-app';
  static const otpGrant = 'urn:edu-erp:grant-type:otp';

  final Settings settings;
  final TokenStore _store;
  final http.Client? _client;

  String? _accessToken;
  DateTime _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _refreshToken;
  Future<void>? _refreshing;

  bool get signedIn => _refreshToken != null;

  /// يزيد مع كل انتقال إلى مدرسة أخرى: الشاشات تبدأ من جديد به.
  int get switches => _switches;
  int _switches = 0;

  Future<void> restore() async {
    _refreshToken = await _store.read();
    notifyListeners();
  }

  core.ApiClient _core([String? accessToken]) {
    final api = core.ApiClient(
      basePath: '${settings.server}/api/core',
      authentication: accessToken == null ? null : (core.HttpBearerAuth()..accessToken = accessToken),
    );
    if (_client != null) api.client = _client;
    // يعرف به صاحب الحساب جهازه في «أجهزتي». المتصفح يعرّف نفسه
    if (!kIsWeb) api.addDefaultHeader('X-Device', defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android');
    return api;
  }

  sis.ApiClient _sis(String accessToken) {
    final api = sis.ApiClient(
      basePath: '${settings.server}/api/sis',
      authentication: sis.HttpBearerAuth()..accessToken = accessToken,
    );
    if (_client != null) api.client = _client;
    return api;
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e) {
      throw AppError.from(e);
    }
  }

  Future<void> requestOtp(String phone) =>
      _guard(() => core.AuthApi(_core()).requestOtp(core.OtpRequest(phone: phone)));

  Future<void> signIn(String phone, String code) async {
    final tokens = await _guard(() => core.AuthApi(_core()).token(otpGrant, clientId, phone: phone, code: code));
    await _accept(tokens!);
    notifyListeners();
    // لغة رسائل ولي الأمر تتبع لغة التطبيق التي اختارها
    unawaited(syncLocale().catchError((_) {}));
  }

  Future<void> _accept(core.TokenResponse tokens) async {
    _accessToken = tokens.accessToken;
    _expiresAt = DateTime.now().add(Duration(seconds: tokens.expiresIn));
    _refreshToken = tokens.refreshToken ?? _refreshToken;
    await _store.write(_refreshToken);
  }

  Future<String> _fresh() async {
    if (_accessToken != null && DateTime.now().isBefore(_expiresAt.subtract(const Duration(seconds: 60)))) {
      return _accessToken!;
    }
    // طلب تجديد واحد مهما تزامنت الطلبات
    await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    return _accessToken!;
  }

  /// حساب واحد في أكثر من مدرسة: ينتقل إلى ملفه في الأخرى بلا دخول جديد. وإن تعذّر بقي حيث هو.
  Future<void> switchTo(String profileId) async {
    await _refreshing;
    if (!signedIn || _profileOf(_accessToken) == profileId) return;
    final moving = _guard(() async {
      final tokens = await core.AuthApi(
        _core(),
      ).token('refresh_token', clientId, refreshToken: _refreshToken, profileId: profileId);
      await _accept(tokens!);
    });
    // الطلبات الأخرى تنتظر: رمز التجديد يُستعمل مرة
    _refreshing = moving.catchError((_) {}).whenComplete(() => _refreshing = null);
    await moving;
    _switches++;
    notifyListeners();
  }

  static String? _profileOf(String? accessToken) {
    try {
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(accessToken!.split('.')[1]))));
      return (claims as Map<String, Object?>)['pid'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> _refresh() async {
    final refresh = _refreshToken;
    if (refresh == null) throw const AppError('invalid_token', 401);
    try {
      final tokens = await core.AuthApi(_core()).token('refresh_token', clientId, refreshToken: refresh);
      await _accept(tokens!);
    } catch (e) {
      final error = AppError.from(e);
      if (error.status == 400 || error.status == 401) await signOut(); // انتهت الجلسة أو أُلغيت
      throw error;
    }
  }

  /// طلب بجلسة: يجدد الرمز عند الحاجة، ويخرج إن رفض الخادم الجلسة.
  Future<T> authed<T>(Future<T> Function(core.ApiClient core, sis.ApiClient sis) call) async {
    final token = await _guard(_fresh);
    try {
      return await call(_core(token), _sis(token));
    } catch (e) {
      final error = AppError.from(e);
      if (error.status == 401) await signOut();
      throw error;
    }
  }

  Future<void> syncLocale() async {
    if (!signedIn) return;
    await authed((c, _) => core.AuthApi(c).setMyLocale(core.LocaleRequest(locale: settings.locale.languageCode)));
  }

  /// الخروج بيد صاحبه: ينهي الخادم الجلسة، والجهاز يخرج ولو تعذّر الاتصال.
  Future<void> leave() async {
    if (signedIn) {
      final ended = authed((c, _) => core.AuthApi(c).signOut());
      await ended.timeout(const Duration(seconds: 5)).catchError((_) {});
    }
    await signOut();
  }

  Future<void> signOut() async {
    _accessToken = null;
    _refreshToken = null;
    _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
    await _store.write(null);
    notifyListeners();
  }
}
