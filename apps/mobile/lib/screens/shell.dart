import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/notices.dart';
import '../state/push.dart';
import '../state/scope.dart';
import '../state/session.dart';
import 'attendance_screen.dart';
import 'home_screen.dart';
import 'invoices_screen.dart';
import 'notifications_screen.dart';

/// ما بعد الدخول: الرئيسية والحضور والفواتير والإشعارات بشريط سفلي كما في لوحة الشاشات؛ والإعدادات من ترويسة الرئيسية.
class Shell extends StatefulWidget {
  const Shell({super.key});

  static const attendance = 1;
  static const notifications = 3;

  /// يفتح تبويبًا، ويغلق ما فوقه من صفحات.
  static void open(BuildContext context, int tab) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    context.findAncestorStateOfType<_ShellState>()?._select(tab);
  }

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _opened = {0}; // التبويب يُحمَّل عند أول فتح له
  Notices? _notices;
  late final Session _session;
  late final int _switches;
  StreamSubscription<PushText>? _arrivals;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _notices?.refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_notices != null) return;
    final scope = AppScope.of(context);
    final notices = _notices = scope.notices;
    _session = scope.session;
    _switches = scope.session.switches;
    _arrivals = notices.arrivals.listen(_announce);
    notices.opened.addListener(_openNotifications);
    // إشعار فتح التطبيق وهو مغلق سبق هذه الشاشة
    if (notices.opened.value > 0) {
      _opened.add(_tab = Shell.notifications);
      notices.opened.value = 0;
    }
  }

  @override
  void dispose() {
    unawaited(_arrivals?.cancel());
    _notices?.opened.removeListener(_openNotifications);
    _lifecycle.dispose();
    super.dispose();
  }

  void _select(int tab) => setState(() => _opened.add(_tab = tab));

  void _openNotifications() {
    // انتقل إلى مدرسة الإشعار: تفتحه رئيسيتها التي ستحل محل هذه
    if (_notices!.opened.value == 0 || _session.switches != _switches) return;
    _notices!.opened.value = 0;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _select(Shell.notifications);
  }

  /// وصل والتطبيق مفتوح: أندرويد لا يعرضه، فيُعرض هنا.
  void _announce(PushText text) {
    if (_tab == Shell.notifications && ModalRoute.of(context)!.isCurrent) return; // أمامه في القائمة
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${text.title}\n${text.body}', maxLines: 4, overflow: TextOverflow.ellipsis),
          duration: const Duration(seconds: 6),
          persist: false,
          action: SnackBarAction(label: l.guardianNoticesView, onPressed: () => _openNow()),
        ),
      );
  }

  void _openNow() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _select(Shell.notifications);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final notices = AppScope.of(context).notices;
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            const HomeScreen(),
            if (_opened.contains(1)) const AttendanceScreen() else const SizedBox(),
            if (_opened.contains(2)) const InvoicesScreen() else const SizedBox(),
            if (_opened.contains(3)) NotificationsScreen(active: _tab == 3) else const SizedBox(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l.guardianNavHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_available_outlined),
            selectedIcon: const Icon(Icons.event_available),
            label: l.guardianNavAttendance,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: l.guardianNavInvoices,
          ),
          NavigationDestination(
            icon: _Unread(notices, const Icon(Icons.notifications_outlined)),
            selectedIcon: _Unread(notices, const Icon(Icons.notifications)),
            label: l.guardianNavNotices,
          ),
        ],
      ),
    );
  }
}

/// عدد غير المقروء فوق الجرس.
class _Unread extends StatelessWidget {
  const _Unread(this.notices, this.icon);
  final Notices notices;
  final Widget icon;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: notices,
    builder: (context, _) => Badge(
      isLabelVisible: notices.unread > 0,
      label: Text(notices.unread > 99 ? '99+' : '${notices.unread}'),
      child: icon,
    ),
  );
}
