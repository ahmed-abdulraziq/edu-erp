import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// نص إشعار وصل والتطبيق مفتوح؛ وهو مغلق يعرضه أندرويد بنفسه.
typedef PushText = ({String title, String body});

/// خدمة الإشعارات الفورية على الجهاز، خلف واجهة ليعمل التطبيق من دونها: المتصفح، ونسخة بلا إعداد Firebase.
abstract interface class Push {
  bool get available;

  /// عنوان الجهاز عند الخدمة، أو null قبل التسجيل.
  String? get address;

  /// يتغيّر العنوان بعد التسجيل، ونادرًا بعده.
  Stream<String> get addresses;

  /// يسأل ولي الأمر إن لم يُسأل؛ والنتيجة هل يعرض الجهاز إشعارات التطبيق.
  Future<bool> allow();
  Future<void> register();

  /// يُبطل العنوان، فلا يصل إشعار إلى جهاز خرج صاحبه ولو تعذّر إبلاغ الخادم.
  Future<void> forget();
  Stream<PushText> get received;

  /// ضُغط إشعار ففُتح التطبيق به، ومعه ملف ولي الأمر الذي أُرسل إليه.
  Stream<String?> get opened;
}

class NoPush implements Push {
  const NoPush();

  @override
  bool get available => false;
  @override
  String? get address => null;
  @override
  Stream<String> get addresses => const Stream.empty();
  @override
  Future<bool> allow() async => true;
  @override
  Future<void> register() async {}
  @override
  Future<void> forget() async {}
  @override
  Stream<PushText> get received => const Stream.empty();
  @override
  Stream<String?> get opened => const Stream.empty();
}

/// Firebase Cloud Messaging. العنوان معرّف التثبيت (FID)، ويُحفظ لأن الخدمة تعلنه عند التسجيل لا عند كل فتح.
class FirebasePush implements Push {
  FirebasePush._(this._messaging, this._prefs) {
    _messaging.onRegistered.listen((id) {
      unawaited(_prefs.setString(_key, id));
      _addresses.add(id);
    });
  }

  static const _key = 'edu.push.address';
  final FirebaseMessaging _messaging;
  final SharedPreferences _prefs;
  final _addresses = StreamController<String>.broadcast();

  /// أندرويد أولًا. وبلا android/app/google-services.json وقت البناء لا إعداد، فيعمل التطبيق بلا إشعارات فورية.
  static Future<Push> load() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return const NoPush();
    try {
      await Firebase.initializeApp();
      return FirebasePush._(FirebaseMessaging.instance, await SharedPreferences.getInstance());
    } catch (e) {
      debugPrint('push is off: $e');
      return const NoPush();
    }
  }

  @override
  bool get available => true;

  @override
  String? get address => _prefs.getString(_key);

  @override
  Stream<String> get addresses => _addresses.stream;

  @override
  Future<bool> allow() async =>
      (await _messaging.requestPermission()).authorizationStatus == AuthorizationStatus.authorized;

  @override
  Future<void> register() => _messaging.register();

  @override
  Future<void> forget() async {
    await _prefs.remove(_key);
    await _messaging.unregister();
  }

  @override
  Stream<PushText> get received => FirebaseMessaging.onMessage
      .where((m) => m.notification != null)
      .map((m) => (title: m.notification!.title ?? '', body: m.notification!.body ?? ''));

  @override
  Stream<String?> get opened async* {
    if (await _messaging.getInitialMessage() case final first?) yield _profile(first); // كان مغلقًا ففتحه الإشعار
    yield* FirebaseMessaging.onMessageOpenedApp.map(_profile);
  }

  static String? _profile(RemoteMessage message) => switch (message.data['profile_id']) {
    final String id when id.isNotEmpty => id,
    _ => null,
  };
}
