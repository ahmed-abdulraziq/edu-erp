import 'dart:convert';

import 'package:edu_guardian/app.dart';
import 'package:edu_guardian/state/session.dart';
import 'package:edu_guardian/state/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خادم وهمي بقدر ما يحتاجه التطبيق، يسجل كل طلب.
class FakeServer {
  final requests = <http.Request>[];
  String code = '471950';
  int refreshes = 0;

  late final client = MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    if (path == '/api/core/auth/otp') return http.Response('', 202);
    if (path == '/api/core/connect/token') {
      final form = Uri.splitQueryString(request.body);
      if (form['grant_type'] == 'refresh_token') refreshes++;
      final ok = form['grant_type'] == 'refresh_token' || form['code'] == code;
      if (!ok) return _json({'error': 'invalid_grant', 'error_description': 'invalid_code'}, 400);
      return _json({'access_token': 'access', 'token_type': 'Bearer', 'expires_in': 600, 'refresh_token': 'refresh'});
    }
    if (request.headers['authorization'] != 'Bearer access') return http.Response('', 401);
    if (path == '/api/core/auth/me') {
      return _json({
        'person_id': 'p1',
        'display_name': {'ar': 'عبدالله القحطاني', 'en': 'Abdullah Alqahtani'},
        'locale': 'ar',
        'is_operator': false,
        'profile': {
          'profile_id': 'g1',
          'tenant_id': 't1',
          'kind': 'guardian',
          'school_name': {'ar': 'مدرسة المثال', 'en': 'Example School'},
        },
        'permissions': <String>[],
        'features': <String>[],
      });
    }
    if (path == '/api/core/auth/me/locale') return http.Response('', 204);
    if (path == '/api/sis/my/children') {
      return _json([
        {
          'id': 's1',
          'student_number': 'S-0001',
          'legal_name': {'ar': 'سارة', 'en': 'Sarah'},
          'status': 'enrolled',
          'grade_name': {'ar': 'الخامس الابتدائي', 'en': 'Grade 5'},
          'section_code': '5A',
        },
      ]);
    }
    return http.Response('', 404);
  });

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  Iterable<String> get paths => requests.map((r) => '${r.method} ${r.url.path}');
}

Future<(FakeServer, Session)> start(WidgetTester tester, {String? refreshToken, String locale = 'ar'}) async {
  SharedPreferences.setMockInitialValues({'edu.locale': locale, 'edu.server': 'http://demo.test'});
  final server = FakeServer();
  final settings = await Settings.load();
  final session = Session(settings, MemoryTokenStore(refreshToken), client: server.client);
  await session.restore();
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GuardianApp(settings: settings, session: session));
  await tester.pumpAndSettle();
  return (server, session);
}

TextDirection directionOf(WidgetTester tester) => Directionality.of(tester.element(find.byType(Scaffold).first));

void main() {
  testWidgets('guardian signs in with phone and OTP, in Arabic from the right', (tester) async {
    final (server, session) = await start(tester);
    expect(directionOf(tester), TextDirection.rtl);
    expect(find.text('الدخول برقم الجوال'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('phone-field')), '0551234412');
    await tester.tap(find.byKey(const Key('send-code')));
    await tester.pumpAndSettle();
    final otp = server.requests.singleWhere((r) => r.url.path == '/api/core/auth/otp');
    expect(jsonDecode(otp.body), {'phone': '+966551234412'});
    expect(find.text('أدخل رمز التحقق'), findsOneWidget);
    expect(find.textContaining('+966 5• ••• 4412'), findsOneWidget);
    expect(find.text('إعادة الإرسال بعد 1:00'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otp-field')), '٤٧١٩٥٠'); // أرقام عربية تُحوّل
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirm-code')));
    await tester.pumpAndSettle();

    final token = Uri.splitQueryString(server.requests.firstWhere((r) => r.url.path == '/api/core/connect/token').body);
    expect(token, containsPair('grant_type', 'urn:edu-erp:grant-type:otp'));
    expect(token, containsPair('client_id', 'guardian-app'));
    expect(token, containsPair('code', '471950'));
    expect(session.signedIn, isTrue);
    expect(find.text('عبدالله القحطاني'), findsOneWidget);
    expect(find.text('مدرسة المثال'), findsOneWidget);
    expect(find.text('سارة'), findsOneWidget);
    expect(find.text('منتظم'), findsOneWidget);
    expect(find.textContaining('الخامس الابتدائي · الشعبة'), findsOneWidget);
    expect(server.paths, contains('PUT /api/core/auth/me/locale'));
  });

  testWidgets('language switches to English from the left without a restart', (tester) async {
    final (server, _) = await start(tester, refreshToken: 'refresh');
    expect(find.text('أبنائي'), findsOneWidget);

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(directionOf(tester), TextDirection.ltr);
    expect(find.text('Settings'), findsWidgets);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('My children'), findsOneWidget);
    expect(find.text('Abdullah Alqahtani'), findsOneWidget);
    expect(find.text('Sarah'), findsOneWidget);
    final locale = server.requests.lastWhere((r) => r.url.path == '/api/core/auth/me/locale');
    expect(jsonDecode(locale.body), {'locale': 'en'});
    expect((await SharedPreferences.getInstance()).getString('edu.locale'), 'en');
  });

  testWidgets('a wrong code shows the reason and clears the cells', (tester) async {
    final (server, session) = await start(tester, locale: 'en');
    expect(directionOf(tester), TextDirection.ltr);
    await tester.enterText(find.byKey(const Key('phone-field')), '551234412');
    await tester.tap(find.byKey(const Key('send-code')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('otp-field')), '000000');
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirm-code')));
    await tester.pumpAndSettle();
    expect(find.text('The code is wrong or has expired.'), findsOneWidget);
    expect(session.signedIn, isFalse);
    expect(find.text('0'), findsNothing);
    await tester.pumpWidget(const SizedBox()); // يوقف عدّاد إعادة الإرسال
  });

  testWidgets('an invalid phone number is refused before any request', (tester) async {
    final (server, _) = await start(tester);
    await tester.enterText(find.byKey(const Key('phone-field')), '0123');
    await tester.tap(find.byKey(const Key('send-code')));
    await tester.pumpAndSettle();
    expect(find.text('أدخل جوالًا سعوديًا يبدأ بـ 05'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('a saved session is renewed on start, and sign out returns to the phone step', (tester) async {
    final (server, session) = await start(tester, refreshToken: 'refresh');
    expect(server.refreshes, 1);
    expect(find.text('عبدالله القحطاني'), findsOneWidget);

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(session.signedIn, isFalse);
    expect(find.text('الدخول برقم الجوال'), findsOneWidget);
  });
}
