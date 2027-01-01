import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:edu_guardian/app.dart';
import 'package:edu_guardian/state/notices.dart';
import 'package:edu_guardian/state/push.dart';
import 'package:edu_guardian/state/session.dart';
import 'package:edu_guardian/state/settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// خادم وهمي بقدر ما يحتاجه التطبيق، يسجل كل طلب.
class FakeServer {
  final requests = <http.Request>[];
  String code = '471950';
  int refreshes = 0;
  bool attendance = true;

  /// المدرسة موقوفة: الخادم يقولها لولي الأمر بلا سبب.
  bool paused = false;

  /// null: المدرسة بلا وحدة النتائج.
  List<Map<String, Object?>>? results = [];
  String? today;
  Map<String, Object?>? cumulative;

  /// null: المدرسة بلا وحدة الوثائق.
  Map<String, Object?>? documents;

  Map<String, Object?>? holiday;
  List<Map<String, Object?>> announcements = [];

  /// null: باقة المدرسة بلا بوابة الطالب.
  Map<String, Object?>? portal;
  int codes = 0;

  /// ملفات الحساب ومدارسها، والمفتوح منها.
  final schools = <String, Map<String, String>>{
    'g1': {'ar': 'مدرسة المثال', 'en': 'Example School'},
  };
  String profile = 'g1';
  final preferences = [
    {'category': 'attendance', 'app': true, 'sms': true, 'app_always': true},
    {'category': 'messages', 'app': true, 'sms': true, 'app_always': false},
  ];

  final devices = [
    for (final (id, system, app) in [('here', 'Android', 'guardian-app'), ('lost', 'iOS', 'guardian-app')])
      {
        'id': id,
        'app': app,
        'browser': null,
        'system': system,
        'school': {'ar': 'مدرسة المثال', 'en': 'Example School'},
        'ip_address': '192.0.2.4',
        'signed_in_at': '2026-12-30T06:00:00Z',
        'last_seen_at': '2026-12-31T06:00:00Z',
        'current': id == 'here',
      },
  ];

  final dataRequests = <Map<String, Object?>>[];

  Map<String, Object?> dataRequest(Map<String, Object?> ask) => {
    'id': 'dr${dataRequests.length + 1}',
    'number': 'DR-2026-00000${dataRequests.length + 1}',
    'kind': ask['kind'],
    'student_id': ask['student_id'],
    'student_name': ask['student_id'] == null ? null : {'ar': 'سارة القحطاني', 'en': 'Sara Alqahtani'},
    'student_number': null,
    'requester_profile_id': 'g1',
    'requester': {'ar': 'عبدالله القحطاني', 'en': 'Abdullah Alqahtani'},
    'requester_kind': 'guardian',
    'source': 'app',
    'field': ask['field'],
    'proposed': ask['proposed'],
    'proposed_en': null,
    'note': ask['note'],
    'status': 'open',
    'received_on': '2026-12-31',
    'due_on': '2027-01-15',
    'extended': false,
    'extension_reason': null,
    'refusal': null,
    'answer': null,
    'handled_at': null,
    'file_until': null,
    'created_at': '2026-12-31T06:00:00Z',
  };

  late final client = MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    if (path == '/api/core/auth/otp') return http.Response('', 202);
    if (path == '/api/core/connect/token') {
      final form = Uri.splitQueryString(request.body);
      if (form['grant_type'] == 'refresh_token') refreshes++;
      final ok = form['grant_type'] == 'refresh_token' || form['code'] == code;
      if (!ok) return _json({'error': 'invalid_grant', 'error_description': 'invalid_code'}, 400);
      profile = form['profile_id'] ?? profile;
      return _json({'access_token': 'access', 'token_type': 'Bearer', 'expires_in': 600, 'refresh_token': 'refresh'});
    }
    if (request.headers['authorization'] != 'Bearer access') return http.Response('', 401);
    if (path == '/api/core/auth/profiles') {
      return _json([
        for (final MapEntry(:key, :value) in schools.entries)
          {'profile_id': key, 'tenant_id': 't-$key', 'kind': 'guardian', 'status': 'active', 'school_name': value},
        {
          'profile_id': 's1',
          'tenant_id': 't9',
          'kind': 'staff',
          'status': 'active',
          'school_name': {'ar': 'مدرسة يعمل فيها', 'en': 'Workplace'},
        },
      ]);
    }
    if (path == '/api/core/auth/me') {
      return _json({
        'person_id': 'p1',
        'display_name': {'ar': 'عبدالله القحطاني', 'en': 'Abdullah Alqahtani'},
        'locale': 'ar',
        'is_operator': false,
        'profile': {'profile_id': profile, 'tenant_id': 't1', 'kind': 'guardian', 'school_name': schools[profile]},
        'permissions': <String>[],
        'campus_permissions': <String>[],
        'campuses': <Object>[],
        'features': <String>[if (documents != null) 'sis.documents', if (portal != null) 'sis.student_portal'],
        'subscription_state': null,
      });
    }
    if (path == '/api/core/me/devices' || path == '/api/core/me/devices/forget') return http.Response('', 204);
    if (path == '/api/core/auth/sign-out') return http.Response('', 204);
    if (path == '/api/core/me/sessions') return _json(devices);
    if (path == '/api/core/me/sessions/lost/end') {
      devices.removeWhere((d) => d['id'] == 'lost');
      return http.Response('', 204);
    }
    if (path == '/api/core/me/notification-preferences') {
      if (request.method == 'PUT') {
        final change = jsonDecode(request.body) as Map<String, Object?>;
        preferences.firstWhere((p) => p['category'] == change['category']).addAll({
          'app': change['app']!,
          'sms': change['sms']!,
        });
      }
      return _json({'categories': preferences});
    }
    if (path == '/api/sis/my/data-requests') {
      if (request.method == 'POST') {
        final saved = dataRequest(jsonDecode(request.body) as Map<String, Object?>);
        dataRequests.insert(0, saved);
        return _json(saved, 201);
      }
      Map<String, Object?> subject(String? id, String ar, {bool adult = false}) => {
        'student_id': id,
        'name': {'ar': ar, 'en': ar},
        'enrolled': id != null,
        'adult': id == null || adult,
        'birth_date': id == null ? null : '2016-03-14',
        'gender': id == null ? null : 'female',
        'nationality': id == null ? null : 'SA',
        'id_number': id == null ? null : '1000000008',
      };
      return _json({
        'subjects': [
          subject(null, 'عبدالله القحطاني'),
          subject('s1', 'سارة القحطاني'),
          subject('s2', 'نورة القحطاني', adult: true),
        ],
        'requests': dataRequests,
      });
    }
    if (path == '/api/sis/my/data-requests/dr1/cancel') {
      dataRequests.removeWhere((r) => r['id'] == 'dr1');
      return http.Response('', 204);
    }
    if (path == '/api/sis/my/data-requests/dr2/file') {
      return _json({'path': 'files/f2?t=x', 'expires_at': '2026-12-31T06:05:00Z'});
    }
    if (path == '/api/sis/my/announcements') return _json(announcements);
    if (path == '/api/sis/my/children/s1/portal') {
      if (portal == null) return _json({'code': 'feature_not_entitled'}, 403);
      if (request.method == 'GET') return _json(portal!);
      portal!.addAll({'status': 'active', 'username': 'school.s-0001', 'consented_at': '2026-12-24T06:00:00Z'});
      return _json({
        'username': 'school.s-0001',
        'code': 'CODE-000${++codes}',
        'expires_at': '2026-12-31T06:00:00Z',
        'page': 'http://portal.test/student',
      });
    }
    if (path == '/api/sis/my/children/s1/portal/stop') {
      portal!.addAll({'status': 'stopped', 'stopped_at': '2026-12-24T07:00:00Z'});
      return _json(portal!);
    }
    if (path == '/api/core/me/notifications/read') {
      for (final n in inbox) {
        n['read'] = true;
      }
      return http.Response('', 204);
    }
    if (path == '/api/core/me/notifications/unread') return _json({'unread': _unread});
    if (path == '/api/core/me/notifications') {
      final limit = int.parse(request.url.queryParameters['limit']!);
      final before = request.url.queryParameters['before'];
      final from = before == null ? 0 : inbox.indexWhere((n) => n['id'] == before) + 1;
      final items = inbox.skip(from).take(limit).toList();
      return _json({'unread': _unread, 'items': items, 'next': from + limit < inbox.length ? items.last['id'] : null});
    }
    if (path == '/api/sis/my/payments') {
      return _json({
        'items': [
          {
            'id': 'p1',
            'receipt_number': 'RC-2099-000009',
            'received_at': '2099-09-03T06:00:00Z',
            'amount': 14000,
            'currency': 'SAR',
            'method': 'mada',
            'invoices': [
              {'invoice_id': 'i1', 'invoice_number': 'FEE-2099-000001', 'amount': 13376.5},
            ],
            'credit': 123.5,
            'refunds': [
              {
                'number': 'RF-2099-000001',
                'at': '2099-09-05T06:00:00Z',
                'amount': 500,
                'way': 'gateway',
                'status': 'succeeded',
              },
              {
                'number': 'RF-2099-000002',
                'at': '2099-09-06T06:00:00Z',
                'amount': 77,
                'way': 'gateway',
                'status': 'failed',
              },
            ],
          },
        ],
      });
    }
    if (path == '/api/sis/my/payments/p1/link') {
      return _json({'path': 'documents/receipt', 'expires_at': '2099-09-01T00:05:00Z'});
    }
    if (path == '/api/core/auth/me/locale') return http.Response('', 204);
    if (paused && path.startsWith('/api/sis/')) return _json({'code': 'service_paused'}, 403);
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
    if (path == '/api/sis/my/attendance/today') {
      if (!attendance) return _json({'code': 'feature_not_entitled'}, 403);
      return _json({
        'date': '2026-12-23',
        'hijri': _hijri,
        'is_school_day': holiday == null,
        'holiday': holiday,
        'children': [
          {
            'student_id': 's1',
            'gender': 'female',
            'status': today,
            'minutes_late': null,
            'recorded_at': today == null ? null : '2026-12-23T04:05:00Z',
          },
        ],
      });
    }
    if (path == '/api/sis/my/children/s1/attendance') {
      return _json({
        'student_id': 's1',
        'gender': 'female',
        'from': '2026-08-23',
        'to': '2026-12-23',
        'term_code': 'T1',
        'counts': {'days': 3, 'present': 1, 'absent': 1, 'late': 1, 'excused': 0},
        'last_absent': '2026-12-23',
        'last_late': '2026-12-22',
        'days': [
          {'date': '2026-12-23', 'hijri': _hijri, 'status': 'absent', 'minutes_late': null},
          {'date': '2026-12-22', 'hijri': _hijri, 'status': 'late', 'minutes_late': 12},
          {'date': '2026-12-21', 'hijri': _hijri, 'status': 'present', 'minutes_late': null},
        ],
      });
    }
    if (path == '/api/sis/my/children/s1/results') {
      if (results == null) return _json({'code': 'feature_not_entitled'}, 403);
      return _json({
        'student_id': 's1',
        'gender': 'female',
        'results': results,
        'cumulative': cumulative,
        'volunteer': null,
      });
    }
    if (path == '/api/sis/my/children/s1/documents') {
      if (documents == null) return _json({'code': 'feature_not_entitled'}, 403);
      return _json(documents!);
    }
    if (path == '/api/sis/my/children/s1/document-requests') {
      final body = jsonDecode(request.body) as Map<String, Object?>;
      final row = _request('r1', body['kind']! as String, 'open', to: body['addressed_to'] as String?);
      (documents!['requests']! as List).add(row);
      return _json(row, 201);
    }
    if (path == '/api/sis/my/document-requests/r1/cancel') {
      (documents!['requests']! as List).clear();
      return http.Response('', 204);
    }
    if (path == '/api/sis/my/documents/d1/link' || path == '/api/sis/my/children/s1/results/r-end/notice') {
      return _json({'path': 'files/token', 'expires_at': '2099-09-01T00:05:00Z'});
    }
    if (path == '/api/sis/my/invoices') {
      if (!fees) return _json({'code': 'feature_not_entitled'}, 403);
      return _json({
        'currency': 'SAR',
        'outstanding': 17545.5,
        'credit': 0,
        'next_due_on': '2099-09-15',
        'next_due_on_hijri': _hijri,
        'items': [_item],
      });
    }
    if (path == '/api/sis/my/invoices/i1') {
      return _json({
        'school': {'ar': 'مدرسة المثال', 'en': null},
        'due_on_hijri': _hijri,
        'qr': base64Encode(List.filled(380, 7)),
        'can_pay_online': true,
        'can_pay_sadad': !paid,
        'sadad': null,
        'invoice': {
          ..._item..remove('due_on_hijri'),
          'year_code': '2099-2100',
          'currency': 'SAR',
          'guardian_id': 'g1',
          'guardian': _text('عبدالله'),
          'students': [
            {'student_id': 's1', 'name': _text('سارة'), 'number': 'S-1', 'grade': _text('الخامس')},
            {'student_id': 's2', 'name': _text('ريم'), 'number': 'S-2', 'grade': _text('الثاني')},
          ],
          'lines': [
            _line('s1', 'الدراسية', 6800, 0, 0),
            _line('s1', 'الكتب', 1110, 0, 166.5),
            _line('s2', 'الدراسية', 6000, 600, 0),
          ],
          'subtotal': 13910,
          'discount': 600,
          'tax': 166.5,
          'total': 13476.5,
          'credited': 100,
          'paid': paid ? 13376.5 : 0,
          'outstanding': paid ? 0 : 13376.5,
          'reporting': null,
          'payments': [
            if (paid)
              {
                'receipt_number': 'RC-2099-000009',
                'received_at': '2099-09-03T06:00:00Z',
                'amount': 13376.5,
                'method': 'mada',
              },
          ],
          'credit_notes': [
            {
              'id': 'c1',
              'number': 'CN-2099-000001',
              'invoice_id': 'i1',
              'invoice_number': 'FEE-2099-000001',
              'guardian': _text('عبدالله'),
              'issued_at': '2099-09-02T00:00:00Z',
              'reason_code': 'correction',
              'note': null,
              'subtotal': 100,
              'tax': 0,
              'total': 100,
              'reporting': null,
            },
          ],
        },
      });
    }
    if (path == '/api/sis/my/invoices/i1/link') {
      return _json({'path': 'documents/tok', 'expires_at': '2099-09-01T00:05:00Z'});
    }
    if (path == '/api/sis/my/invoices/i1/sadad') {
      return _json({
        'number': '472858584297',
        'biller_code': '901',
        'biller_name': 'رسوم',
        'amount': 13376.5,
        'currency': 'SAR',
        'expires_on': '2099-10-01',
        'expires_on_hijri': _hijri,
      });
    }
    if (path == '/api/sis/my/invoices/i1/checkout') return _json({'url': 'https://gateway.test/i/1'});
    return http.Response('', 404);
  });

  bool fees = true;
  bool paid = false;

  /// الأحدث أولًا.
  final inbox = <Map<String, Object?>>[];
  int get _unread => inbox.where((n) => n['read'] == false).length;
  void notify(String id, String template, String title, String body, [Map<String, String> refs = const {}]) =>
      inbox.insert(0, {
        'id': id,
        'category': template.split('.').first,
        'template': template,
        'title': _text(title),
        'body': _text(body),
        'refs': refs,
        'sent_at': DateTime.now().toUtc().toIso8601String(),
        'read': false,
      });

  static Map<String, Object?> _text(String ar) => {'ar': ar, 'en': null};
  static const _hijri = {'ar': '19 محرم 1523هـ', 'en': '19 Muharram 1523 AH'};
  static Map<String, Object?> get _item => {
    'id': 'i1',
    'number': 'FEE-2099-000001',
    'installment_seq': 1,
    'is_opening_balance': false,
    'is_final': false,
    'issued_at': '2099-09-01T03:00:00Z',
    'due_on': '2099-09-15',
    'due_on_hijri': _hijri,
    'total': 17645.5,
    'outstanding': 17545.5,
    'students': [_text('سارة'), _text('ريم')],
  };
  static Map<String, Object?> _line(String student, String item, double amount, double discount, double tax) => {
    'id': '$student$item',
    'student_id': student,
    'item': _text(item),
    'amount': amount,
    'discount': discount,
    'discounts': discount > 0 ? [_text('الإخوة: الثاني')] : <Object>[],
    'tax_code': 'x',
    'tax_rate': tax > 0 ? 15 : 0,
    'tax_amount': tax,
    'total': amount - discount + tax,
    'credited_amount': 0,
    'credited_tax': 0,
  };

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  Iterable<String> get paths => requests.map((r) => '${r.method} ${r.url.path}');
}

Future<(FakeServer, Session)> start(
  WidgetTester tester, {
  String? refreshToken,
  String locale = 'ar',
  Push push = const NoPush(),
}) async {
  SharedPreferences.setMockInitialValues({'edu.locale': locale, 'edu.server': 'http://demo.test'});
  final server = FakeServer();
  final settings = await Settings.load();
  final session = Session(settings, MemoryTokenStore(refreshToken), client: server.client);
  await session.restore();
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final notices = Notices(session, push);
  addTearDown(notices.dispose);
  await tester.pumpWidget(GuardianApp(settings: settings, session: session, notices: notices));
  await tester.pumpAndSettle();
  return (server, session);
}

Finder _tile(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.byType(CheckboxListTile));

TextDirection directionOf(WidgetTester tester) => Directionality.of(tester.element(find.byType(Scaffold).first));

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('phone-field')), '0551234412');
  await tester.tap(find.byKey(const Key('send-code')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('otp-field')), '471950');
  await tester.pump();
  await tester.tap(find.byKey(const Key('confirm-code')));
  await tester.pumpAndSettle();
}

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
    expect(find.text('لم يُسجَّل بعد'), findsOneWidget);
    expect(find.textContaining('الخامس الابتدائي · الشعبة'), findsOneWidget);
    expect(server.paths, contains('PUT /api/core/auth/me/locale'));
  });

  testWidgets('language switches to English from the left without a restart', (tester) async {
    final (server, _) = await start(tester, refreshToken: 'refresh');
    expect(find.text('أبنائي اليوم'), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(directionOf(tester), TextDirection.ltr);
    expect(find.text('Settings'), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('My children today'), findsOneWidget);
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

    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(session.signedIn, isFalse);
    expect(find.text('الدخول برقم الجوال'), findsOneWidget);
  });

  testWidgets('the guardian sees what is due, opens the invoice and its PDF', (tester) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final (server, _) = await start(tester, refreshToken: 'refresh');
    expect(find.text('المستحق على الأسرة'), findsOneWidget);
    expect(find.textContaining('17,545.50'), findsOneWidget);
    expect(find.textContaining('15 سبتمبر 2099'), findsOneWidget);

    await tester.tap(find.text('عرض الفاتورة والدفع'));
    await tester.pumpAndSettle();
    expect(find.textContaining('فاتورة القسط'), findsOneWidget);
    expect(find.text('سارة · الخامس'), findsOneWidget);
    expect(find.textContaining('الإخوة: الثاني: \u2066−600'), findsOneWidget);
    expect(find.textContaining('إشعار دائن'), findsOneWidget);
    expect(find.text('ضريبة القيمة المضافة'), findsOneWidget);
    expect(find.textContaining('19 محرم 1523هـ'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('رمز الفاتورة الإلكترونية'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-pdf')));
    await tester.pumpAndSettle();
    expect(launcher.opened, ['http://demo.test/api/sis/documents/tok']);
    expect(server.paths, contains('POST /api/sis/my/invoices/i1/link'));

    launcher.works = false;
    await tester.tap(find.byKey(const Key('open-pdf')));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر فتح الملف. حاول مرة أخرى.'), findsOneWidget);
  });

  testWidgets('the guardian pays on the gateway page and sees the payment on return', (tester) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final (server, _) = await start(tester, refreshToken: 'refresh');
    await tester.tap(find.text('عرض الفاتورة والدفع'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('pay')));
    expect(find.textContaining('13,376.50'), findsWidgets);
    await tester.tap(find.byKey(const Key('pay')));
    await tester.pumpAndSettle();
    expect(launcher.opened, ['https://gateway.test/i/1']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('نتأكد من الدفع. يظهر هنا خلال لحظات.'), findsOneWidget);
    server.paid = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('تم الدفع. تجد الإيصال في الإيصالات.'), findsOneWidget);
    expect(find.textContaining('مدفوع في'), findsOneWidget);
    expect(find.byKey(const Key('pay')), findsNothing);
  });

  testWidgets('the guardian gets a SADAD number, copies it, and sees the payment after the bank app', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final (server, _) = await start(tester, refreshToken: 'refresh');
    await tester.tap(find.text('عرض الفاتورة والدفع'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sadad')));
    await tester.tap(find.byKey(const Key('sadad')));
    await tester.pumpAndSettle();
    expect(find.text('4728 5858 4297'), findsOneWidget);
    expect(find.textContaining('901'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('sadad-copy')));
    await tester.tap(find.byKey(const Key('sadad-copy')));
    await tester.pumpAndSettle();
    expect(copied, '472858584297'); // متصلًا كما يطلبه البنك

    server.paid = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('تم الدفع. تجد الإيصال في الإيصالات.'), findsOneWidget);
    expect(find.byKey(const Key('sadad-number')), findsNothing);
  });

  testWidgets('the guardian sees the absence today and the days of the term', (tester) async {
    final (server, _) = await start(tester, refreshToken: 'refresh');
    expect(find.text('أبنائي اليوم'), findsOneWidget);
    expect(find.text('لم يُسجَّل بعد'), findsOneWidget);

    // حُفظ الحضور ووصله الإشعار: عاد إلى التطبيق فرأى الحالة بلا سحب للتحديث
    server.today = 'absent';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20)); // تحديث بلا مؤشر، فلا إطار يُنتظر
    }
    expect(
      find.descendant(of: find.byKey(const Key('today-s1')), matching: find.textContaining('غائبة')),
      findsOneWidget,
    );

    await tester.tap(find.text('الحضور'));
    await tester.pumpAndSettle();
    expect(find.text('سارة · هذا الفصل'), findsOneWidget);
    expect(find.text('متأخرة \u206612\u2069 د'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('تواصل مع المدرسة'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
  });

  testWidgets('a holiday is named, and the announcements of the school are on the first page', (tester) async {
    final (server, _) = await start(tester);
    server.holiday = FakeServer._text('إجازة اليوم الوطني');
    server.announcements = [
      {
        'id': 'a1',
        'title': FakeServer._text('معرض العلوم'),
        'text': FakeServer._text('الأحد في بهو المدرسة.'),
        'starts_on': '2026-12-20',
        'ends_on': '2026-12-31',
      },
    ];
    await signIn(tester);
    expect(find.text('إجازة اليوم: إجازة اليوم الوطني'), findsOneWidget);
    expect(find.text('لم يُسجَّل بعد'), findsNothing); // لا حالة تُنتظر في إجازة
    await tester.scrollUntilVisible(find.text('معرض العلوم'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('الأحد في بهو المدرسة.'), findsOneWidget);
  });

  testWidgets('the guardian turns school messages off, and cannot turn the absence notice off', (tester) async {
    final (server, _) = await start(tester, refreshToken: 'refresh');
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-preferences')));
    await tester.pumpAndSettle();
    expect(find.text('يبقى دائمًا'), findsOneWidget);
    await tester.tap(find.byKey(const Key('attendance-app')));
    await tester.pumpAndSettle();
    expect(server.paths, isNot(contains('PUT /api/core/me/notification-preferences')));

    await tester.tap(find.byKey(const Key('messages-sms')));
    await tester.pumpAndSettle();
    final change = server.requests.singleWhere((r) => r.method == 'PUT' && r.url.path.endsWith('preferences'));
    expect(jsonDecode(change.body), {'category': 'messages', 'app': true, 'sms': false});
    expect(tester.widget<CheckboxListTile>(_tile('messages-sms')).value, isFalse);
    expect(tester.widget<CheckboxListTile>(_tile('messages-app')).value, isTrue);
  });

  testWidgets('the guardian signs a lost phone out, and signing out here ends the session on the server', (
    tester,
  ) async {
    final (server, _) = await start(tester, refreshToken: 'refresh');
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-devices')));
    await tester.pumpAndSettle();
    expect(find.text('هذا الجهاز'), findsOneWidget);
    expect(find.byKey(const Key('end-here')), findsNothing);
    await tester.tap(find.byKey(const Key('end-lost')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-end')));
    await tester.pumpAndSettle();
    expect(server.paths, contains('POST /api/core/me/sessions/lost/end'));
    expect(find.text('iOS'), findsNothing);
    expect(find.byKey(const Key('end-others')), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('sign-out')), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(server.paths, contains('POST /api/core/auth/sign-out'));
    expect(find.byKey(const Key('phone-field')), findsOneWidget);
  });

  testWidgets('the guardian asks for a correction and a copy, cancels one, and downloads the other', (tester) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final (server, _) = await start(tester, refreshToken: 'refresh');
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('open-data')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-data')));
    await tester.pumpAndSettle();
    expect(find.text('لم تطلب شيئًا بعد.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('ask-correction')));
    await tester.pumpAndSettle();
    expect(find.textContaining('نورة القحطاني: بلغ 18'), findsOneWidget); // ولا تظهر في الاختيار
    expect(find.byKey(const Key('about-2')), findsNothing);
    await tester.tap(find.byKey(const Key('field-gender')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byKey(const Key('send'))).onPressed, isNull);
    await tester.tap(find.byKey(const Key('field-id_number')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1000000008'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('proposed')), '1000000016');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(server.dataRequests.single, containsPair('field', 'id_number'));
    expect(server.dataRequests.single, containsPair('student_id', 's1'));
    expect(find.text('تصحيح رقم الهوية: سارة القحطاني'), findsOneWidget);
    expect(find.text('ترد المدرسة قبل 15 يناير 2027'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('ask-access')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ask-access')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('about-0'))); // نفسه
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(server.dataRequests.first, containsPair('student_id', null));

    server.dataRequests.first.addAll({'status': 'done', 'file_until': '2027-01-14T06:00:00Z'});
    // رسالتا «وصل طلبك» فوق أسفل الشاشة حتى تختفيا
    for (var i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byKey(const Key('cancel-dr1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cancel-dr1')));
    await tester.pumpAndSettle();
    expect(find.text('تصحيح رقم الهوية: سارة القحطاني'), findsNothing);
    expect(find.text('نسخة من البيانات: بياناتي'), findsOneWidget);
    expect(find.text('جاهزة حتى 14 يناير 2027'), findsOneWidget);
    await tester.tap(find.byKey(const Key('download-dr2')));
    await tester.pumpAndSettle();
    expect(launcher.opened.last, endsWith('/api/sis/files/f2?t=x'));
  });

  testWidgets('the guardian consents to a portal account, hands over the code, and stops it', (tester) async {
    final (server, _) = await start(tester);
    server.portal = {
      'open': true,
      'status': 'none',
      'username': null,
      'consented_by': null,
      'consented_at': null,
      'stopped_at': null,
      'stopped_by_school': false,
    };
    await signIn(tester);
    await tester.tap(find.byKey(const Key('portal-s1')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byKey(const Key('portal-create'))).onPressed, isNull); // بلا موافقة لا حساب
    await tester.tap(find.byKey(const Key('portal-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('portal-create')));
    await tester.pumpAndSettle();
    final consent = server.requests.singleWhere((r) => r.method == 'POST' && r.url.path.endsWith('/portal'));
    expect(jsonDecode(consent.body), {'consent': true});
    expect(find.text('CODE-0001'), findsOneWidget);
    expect(find.text('http://portal.test/student'), findsOneWidget);
    expect(find.textContaining('31 ديسمبر 2026'), findsOneWidget);

    await tester.tap(find.byKey(const Key('portal-new-code')));
    await tester.pumpAndSettle();
    expect(find.text('CODE-0002'), findsOneWidget);

    await tester.tap(find.byKey(const Key('portal-stop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('portal-stop-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('CODE-0002'), findsNothing);
    expect(find.byKey(const Key('portal-create')), findsOneWidget);

    server.portal!['stopped_by_school'] = true; // أوقفته المدرسة: لا يعيده
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('portal-s1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('أوقفت المدرسة'), findsOneWidget);
    expect(find.byKey(const Key('portal-create')), findsNothing);
  });

  testWidgets('a push reaches the device of whoever signed in, and stops at sign out', (tester) async {
    final push = FakePush();
    final (server, session) = await start(tester, push: push);
    expect(server.paths, isNot(contains('PUT /api/core/me/devices'))); // لا يُسجَّل جهاز قبل الدخول
    await signIn(tester);
    final device = server.requests.singleWhere((r) => r.url.path == '/api/core/me/devices');
    expect(jsonDecode(device.body), {'token': 'fid-1', 'platform': 'android', 'app_version': appVersion});
    expect(find.byType(Badge), findsWidgets);
    expect(find.text('آخر الإشعارات'), findsNothing);

    // وصل والتطبيق مفتوح: يُعرض، ويزيد العدد، وتتحدث الرئيسية
    server.today = 'absent';
    server.notify('n1', 'attendance.absent', 'غياب سارة', 'سُجّلت سارة غائبة اليوم.', {'student_id': 's1'});
    push.arrive('المدرسة', 'سُجّل غياب اليوم');
    await tester.pumpAndSettle();
    expect(find.textContaining('سُجّل غياب اليوم'), findsOneWidget);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('1')), findsOneWidget);
    expect(find.text('آخر الإشعارات'), findsOneWidget);
    expect(find.text('غياب سارة'), findsOneWidget);
    expect(find.textContaining('غائبة \u2066'), findsOneWidget);

    await tester.tap(find.text('عرض'));
    await tester.pumpAndSettle();
    expect(server.paths, contains('POST /api/core/me/notifications/read'));
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('1')), findsNothing);
    await tester.tap(find.text('غياب سارة').last);
    await tester.pumpAndSettle();
    expect(find.text('سارة · هذا الفصل'), findsOneWidget);

    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    final forget = server.requests.singleWhere((r) => r.url.path == '/api/core/me/devices/forget');
    expect(jsonDecode(forget.body), {'token': 'fid-1'});
    expect(push.address, isNull);
    expect(session.signedIn, isFalse);
    expect(find.text('الدخول برقم الجوال'), findsOneWidget);
  });

  testWidgets('tapping a push opens the notifications, and each leads to what it is about', (tester) async {
    final push = FakePush(allowed: false)..tap(); // كان التطبيق مغلقًا
    final (server, _) = await start(tester, push: push);
    for (var i = 1; i <= 22; i++) {
      server.notify('n$i', 'fees.reminder', 'تذكير $i', 'يستحق القسط قريبًا.', {'invoice_id': 'i1'});
    }
    server.notify('n23', 'fees.receipt', 'إيصال', 'وصلت دفعتك.', {'payment_id': 'p1'});
    await signIn(tester);
    expect(find.textContaining('إشعارات الجهاز مغلقة'), findsOneWidget);
    expect(find.text('تذكير 22'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('older-notices')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('older-notices')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('تذكير 1'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.byKey(const Key('older-notices')), findsNothing);
    await tester.tap(find.text('تذكير 1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('فاتورة القسط'), findsOneWidget);
    push.tap(); // ضغط إشعارًا وهو في صفحة أخرى
    await tester.pumpAndSettle();
    expect(find.textContaining('فاتورة القسط'), findsNothing);

    await tester.scrollUntilVisible(find.text('إيصال'), -300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('إيصال'));
    await tester.pumpAndSettle();
    expect(find.text('الإيصالات'), findsOneWidget);
  });

  testWidgets('a guardian with children in two schools sees both from one account', (tester) async {
    final (server, session) = await start(tester, refreshToken: 'refresh');
    expect(find.byIcon(Icons.unfold_more), findsNothing); // مدرسة واحدة: لا شيء يُبدَّل
    server.schools['g2'] = {'ar': 'مدرسة جدة', 'en': 'Jeddah School'};
    await session.syncLocale();
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1200);
    await tester.pumpAndSettle();

    expect(find.text('مدرسة يعمل فيها'), findsNothing); // عمله ليس مدرسة أبنائه
    await tester.tap(find.byKey(const Key('school-chip')));
    await tester.pumpAndSettle();
    expect(find.text('مدارس أبنائك'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'مدرسة جدة'));
    await tester.pumpAndSettle();
    final form = Uri.splitQueryString(server.requests.lastWhere((r) => r.url.path == '/api/core/connect/token').body);
    expect(form, containsPair('grant_type', 'refresh_token'));
    expect(form, containsPair('profile_id', 'g2'));
    expect(find.descendant(of: find.byKey(const Key('school-chip')), matching: find.text('مدرسة جدة')), findsOneWidget);

    await tester.scrollUntilVisible(find.text('لك ملف في مدرسة أخرى'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('مدرسة المثال'));
    await tester.pumpAndSettle();
    expect(server.profile, 'g1');
    expect(session.signedIn, isTrue);
  });

  testWidgets('a notice from the other school opens that school', (tester) async {
    final push = FakePush();
    final (server, _) = await start(tester, refreshToken: 'refresh', push: push);
    server.schools['g2'] = {'ar': 'مدرسة جدة', 'en': 'Jeddah School'};
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    push.tap('g2');
    await tester.pumpAndSettle();
    expect(server.profile, 'g2');
    expect(find.byType(BackButton), findsNothing); // صفحة المدرسة الأولى أُغلقت
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);
  });

  testWidgets('the guardian finds the receipt of every payment', (tester) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    await start(tester, refreshToken: 'refresh', locale: 'en');
    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-receipts')));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 September 2099 · mada'), findsOneWidget);
    expect(find.textContaining('FEE-2099-000001'), findsOneWidget);
    expect(find.textContaining('Kept as your credit'), findsOneWidget);
    expect(find.textContaining('refunded to you on 5 September 2099'), findsOneWidget);
    expect(find.textContaining('RF-2099-000002'), findsNothing); // رفضته البوابة وعاد رصيدًا
    await tester.tap(find.textContaining('RC-2099-000009'));
    await tester.pumpAndSettle();
    expect(launcher.opened, ['http://demo.test/api/sis/documents/receipt']);
  });

  test('the version sent with the device is the one in pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
  });

  testWidgets('a published result opens from the home page and from its notice', (tester) async {
    final (server, _) = await start(tester);
    server.results = [_result('end', average: 93.75), _result('mid')];
    server.cumulative = {'value': 88.25, 'complete': false, 'years': <Object>[]};
    server.notify('n1', 'results.term', 'نتيجة سارة', 'نُشرت نتيجة سارة. افتح التطبيق لعرضها.', {'student_id': 's1'});
    await signIn(tester);
    await tester.tap(find.byKey(const Key('results-s1')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byKey(const Key('average-card')), matching: find.textContaining('93.75')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key('cumulative')), matching: find.textContaining('88.25')),
      findsOneWidget,
    );
    expect(find.text('ب'), findsOneWidget); // 85 في الرياضيات
    expect(find.textContaining('نظام نور'), findsOneWidget);
    expect(find.byKey(const Key('result-pdf')), findsNothing); // مدرسة بلا وحدة الوثائق

    await tester.tap(find.byKey(const Key('release-mid-T1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('average-card')), findsNothing);
    expect(find.textContaining('قصير 1: \u206616.5\u2069 من \u206620\u2069'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نتيجة سارة'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('average-card')), findsOneWidget);
  });

  testWidgets('the guardian opens a document, requests another and cancels it', (tester) async {
    final launcher = FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final (server, _) = await start(tester);
    server.documents = _documents();
    await signIn(tester);
    await tester.tap(find.byKey(const Key('documents-s1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2027-000411'), findsOneWidget);
    expect(find.text('ينقص الملف'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-d1')));
    await tester.pumpAndSettle();
    expect(launcher.opened.last, endsWith('/api/sis/files/token'));

    await tester.dragUntilVisible(find.byKey(const Key('request-send')), find.byType(ListView), const Offset(0, -200));
    await tester.tap(find.byKey(const Key('kind-conduct')));
    await tester.enterText(find.byKey(const Key('request-to')), 'السفارة');
    await tester.tap(find.byKey(const Key('request-send')));
    await tester.pumpAndSettle();
    final sent = server.requests.lastWhere((r) => r.method == 'POST' && r.url.path.endsWith('/document-requests'));
    expect(jsonDecode(sent.body), {'kind': 'conduct', 'addressed_to': 'السفارة', 'note': null});
    await tester.dragUntilVisible(find.byKey(const Key('cancel-r1')), find.byType(ListView), const Offset(0, 200));
    expect(find.text('قيد التجهيز'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancel-r1')));
    await tester.pumpAndSettle();
    expect(find.text('قيد التجهيز'), findsNothing);
  });

  testWidgets('a subject still owed from the first term says so, though the last mark passed', (tester) async {
    final (server, _) = await start(tester, locale: 'en');
    server.results = [
      _result('end', average: 70, status: 'failed', terms: [41, 85]),
    ];
    await signIn(tester);
    await tester.tap(find.byKey(const Key('results-s1')));
    await tester.pumpAndSettle();
    expect(find.text('Not passed'), findsOneWidget);
    expect(find.textContaining('\u206641\u2069'), findsOneWidget);
  });

  testWidgets('no results published, or no results module: nothing to open', (tester) async {
    final (server, _) = await start(tester);
    server.results = null;
    await signIn(tester);
    expect(find.text('سارة'), findsWidgets);
    expect(find.byKey(const Key('results-s1')), findsNothing);
  });

  testWidgets('a school without attendance shows the children only', (tester) async {
    final (server, _) = await start(tester);
    server.attendance = false;
    await signIn(tester);
    expect(find.text('أبنائي'), findsOneWidget);
    expect(find.text('لم يُسجَّل بعد'), findsNothing);
  });

  testWidgets('a school without fees still opens, without a due card', (tester) async {
    final (server, _) = await start(tester, locale: 'en');
    server.fees = false;
    await signIn(tester);
    expect(find.text('Sarah'), findsOneWidget);
    expect(find.byKey(const Key('due-card')), findsNothing);
    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No invoices yet'), findsOneWidget);
  });

  testWidgets('a paused school says the service is not available, and nothing about its subscription', (tester) async {
    final (server, _) = await start(tester);
    server.paused = true;
    await signIn(tester);
    expect(find.textContaining('الخدمة غير متاحة الآن'), findsOneWidget);
    expect(find.textContaining('اشتراك'), findsNothing);
  });
}

Map<String, Object?> _request(String id, String kind, String status, {String? to, String? reason}) => {
  'id': id,
  'student_id': 's1',
  'student_name': {'ar': 'سارة', 'en': 'Sarah'},
  'student_number': 'S-0001',
  'guardian': null,
  'kind': kind,
  'addressed_to': to,
  'note': null,
  'status': status,
  'created_at': '2026-12-24T06:12:00Z',
  'document_id': null,
  'decline_reason': reason,
};

Map<String, Object?> _documents() => {
  'documents': [
    {
      'id': 'd1',
      'number': '2027-000411',
      'kind': 'enrollment',
      'result_kind': null,
      'student_id': 's1',
      'student_name': {'ar': 'سارة', 'en': 'Sarah'},
      'student_number': 'S-0001',
      'issued_at': '2026-12-24T06:12:00Z',
      'by_guardian': false,
      'status': 'valid',
      'revoke_reason': null,
      'visible_to_guardian': true,
      'addressed_to': null,
    },
  ],
  'results': <Object>[],
  'requests': <Object>[_request('r0', 'statement', 'declined', reason: 'ينقص الملف')],
};

Map<String, Object?> _result(
  String kind, {
  double? average,
  String status = 'in_progress',
  List<int> terms = const [],
}) => {
  'release_id': 'r-$kind',
  'academic_year': '2026-2027',
  'term': {'id': 't1', 'code': 'T1', 'starts_on': '2026-08-23', 'ends_on': '2027-01-10'},
  'published_at': '2026-12-24T08:00:00Z',
  'corrected': false,
  'result': {
    'kind': kind,
    'term_code': 'T1',
    'grade': {'ar': 'الخامس الابتدائي', 'en': 'Grade 5'},
    'section': '5A',
    'year_complete': false,
    'basis': 'year',
    'pass_mark': 50,
    'outcome': 'in_progress',
    'has_average': true,
    'average': average,
    'year_average': null,
    'attendance': average == null ? null : 100,
    'absent_days': 0,
    'conduct': average == null ? null : 95,
    'conduct_note': null,
    'subjects': [
      {
        'subject_id': 'm',
        'subject': {'ar': 'الرياضيات', 'en': 'Mathematics'},
        'model': 'final',
        'in_average': true,
        'parts': [
          if (kind == 'mid')
            {
              'code': null,
              'name': {'ar': 'قصير 1', 'en': 'Test 1'},
              'score': 16.5,
              'max': 20,
              'absence': null,
            }
          else
            {'code': 'final', 'name': null, 'score': 30.25, 'max': 40, 'absence': null},
        ],
        'absence': null,
        'mark': kind == 'mid' ? null : 85,
        'grade': kind == 'mid' ? null : 'B',
        'level': null,
        'note': null,
        'terms': [
          for (final (i, mark) in terms.indexed)
            {
              'term_id': 't${i + 1}',
              'term_code': 'T${i + 1}',
              'mark': mark,
              'grade': 'B',
              'absence': null,
              'first_mark': null,
            },
        ],
        'year_mark': null,
        'year_grade': null,
        'status': status,
        'retakes': <Object>[],
      },
    ],
  },
};

/// خدمة الإشعارات الفورية كما يراها التطبيق.
class FakePush implements Push {
  FakePush({this.allowed = true});
  bool allowed;
  final _addresses = StreamController<String>.broadcast();
  final _received = StreamController<PushText>.broadcast();
  final _opened = StreamController<String?>();

  @override
  String? address;
  @override
  bool get available => true;
  @override
  Stream<String> get addresses => _addresses.stream;
  @override
  Stream<PushText> get received => _received.stream;
  @override
  Stream<String?> get opened => _opened.stream;
  @override
  Future<bool> allow() async => allowed;
  @override
  Future<void> register() async => _addresses.add(address = 'fid-1');
  @override
  Future<void> forget() async => address = null;

  void arrive(String title, String body) => _received.add((title: title, body: body));
  void tap([String? profileId]) => _opened.add(profileId);
}

class FakeLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  final opened = <String>[];
  bool works = true;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (works) opened.add(url);
    return works;
  }
}
