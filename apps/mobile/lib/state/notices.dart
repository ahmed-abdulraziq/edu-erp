import 'dart:async';

import 'package:edu_core_api/api.dart' as core;
import 'package:flutter/foundation.dart';

import 'push.dart';
import 'session.dart';

/// رقم النسخة المرسل مع تسجيل الجهاز؛ يطابق pubspec.yaml (يفحصه اختبار).
const appVersion = '0.6.0';

/// الإشعارات على هذا الجهاز: تسجيله باسم من دخل، وعدد غير المقروء، وما يصل والتطبيق مفتوح.
class Notices extends ChangeNotifier {
  Notices(this._session, [this._push = const NoPush()]) {
    _session.addListener(_follow);
    _subscriptions = [
      _push.addresses.listen(_register),
      _push.received.listen((text) {
        _arrivals.add(text);
        arrived.value++;
        unawaited(refresh());
      }),
      _push.opened.listen(_open),
    ];
    _follow();
  }

  final Session _session;
  final Push _push;
  late final List<StreamSubscription<Object?>> _subscriptions;
  final _arrivals = StreamController<PushText>.broadcast();
  bool _signedIn = false;
  int _switches = 0;
  int _unread = 0;
  bool _blocked = false;

  /// يزيد مع كل إشعار جديد: الشاشات المعروضة تُحدَّث به.
  final arrived = ValueNotifier(0);

  /// يزيد مع كل ضغطة على إشعار خارج التطبيق.
  final opened = ValueNotifier(0);
  Stream<PushText> get arrivals => _arrivals.stream;

  int get unread => _unread;
  set unread(int value) {
    if (value == _unread) return;
    _unread = value;
    notifyListeners();
  }

  /// ولي الأمر منع إشعارات التطبيق من هاتفه.
  bool get blocked => _blocked;

  /// الإشعار من مدرسة أخرى في الحساب: يفتحها هي، ففيها صندوقه.
  Future<void> _open(String? profileId) async {
    if (profileId != null) await _session.switchTo(profileId).catchError((_) {});
    opened.value++;
    arrived.value++;
  }

  void _follow() {
    if (_session.switches != _switches) {
      _switches = _session.switches;
      unread = 0;
      unawaited(refresh());
    }
    if (_session.signedIn == _signedIn) return;
    _signedIn = _session.signedIn;
    if (_signedIn) {
      unawaited(_begin());
    } else {
      _unread = 0;
      unawaited(_push.forget().catchError((_) {}));
    }
  }

  Future<void> _begin() async {
    unawaited(refresh());
    if (!_push.available) return;
    try {
      _blocked = !await _push.allow();
      notifyListeners();
      // يُسجَّل ولو منعها: إن فعّلها لاحقًا من إعدادات الهاتف وصلته بلا دخول جديد
      if (_push.address case final known?) unawaited(_register(known));
      await _push.register();
    } catch (e) {
      debugPrint('push registration failed: $e'); // بلا خدمات Google أو بلا شبكة: المحاولة التالية عند الفتح القادم
    }
  }

  Future<void> _register(String address) async {
    if (!_session.signedIn) return;
    try {
      await _session.authed(
        (c, _) => core.NotificationsApi(
          c,
        ).registerDevice(core.DeviceRequest(token: address, platform: 'android', appVersion: appVersion)),
      );
    } catch (e) {
      debugPrint('device registration failed: $e');
    }
  }

  Future<void> refresh() async {
    if (!_session.signedIn) return;
    try {
      final count = await _session.authed((c, _) => core.NotificationsApi(c).countUnreadNotifications());
      unread = count!.unread;
    } catch (_) {
      // العدد القديم يبقى حتى السؤال التالي
    }
  }

  Future<core.Inbox> page({String? before, int limit = 20}) async {
    final inbox = await _session.authed(
      (c, _) => core.NotificationsApi(c).listMyNotifications(before: before, limit: limit),
    );
    return inbox!;
  }

  Future<void> markRead() async {
    await _session.authed((c, _) => core.NotificationsApi(c).markNotificationsRead(core.ReadRequest(ids: null)));
    unread = 0;
  }

  /// قبل الخروج بيد ولي الأمر: يُبلَّغ الخادم أن الجهاز لم يعد له. ولا يعطّل الخروج إن تعذّر.
  Future<void> leave() async {
    final address = _push.address;
    if (address == null) return;
    try {
      await _session
          .authed((c, _) => core.NotificationsApi(c).forgetDevice(core.DeviceToken(token: address)))
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('forgetting the device failed: $e');
    }
  }

  @override
  void dispose() {
    _session.removeListener(_follow);
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    unawaited(_arrivals.close());
    arrived.dispose();
    opened.dispose();
    super.dispose();
  }
}
