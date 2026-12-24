import 'dart:async';

import 'package:edu_core_api/api.dart' as core;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/notices.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/money.dart';
import 'documents_screen.dart';
import 'invoices_screen.dart';
import 'receipts_screen.dart';
import 'results_screen.dart';
import 'shell.dart';

/// «اليوم 07:33 · الحضور»
String noticeWhen(AppLocalizations l, core.InboxItem item, Locale locale) {
  final at = item.sentAt.toLocal();
  final time = ltr(DateFormat('HH:mm', 'en').format(at));
  final when = DateUtils.isSameDay(at, DateTime.now())
      ? l.guardianNoticesToday(time)
      : '${longDate(at, locale, weekday: false)} $time';
  final category = switch (item.category) {
    'attendance' => l.guardianNoticesAttendance,
    'fees' => l.guardianNoticesFees,
    'results' => l.guardianResultsNotice,
    'documents' => l.guardianDocsNotice,
    _ => l.guardianNoticesSchool,
  };
  return '$when · $category';
}

/// ما يتحدث عنه الإشعار: فاتورته أو إيصاله أو حضور الابن أو نتيجته. null: لا شيء يُفتح.
VoidCallback? noticeTarget(BuildContext context, core.InboxItem item) {
  final invoice = item.refs['invoice_id'];
  if (item.refs.containsKey('payment_id')) return () => openReceipts(context);
  if (invoice != null) return () => openInvoice(context, invoice);
  final child = item.refs['student_id'];
  if (item.category == 'documents' && child != null) return () => openDocuments(context, child);
  if (item.category == 'results' && child != null) return () => openResults(context, child);
  if (item.category == 'attendance') return () => Shell.open(context, Shell.attendance);
  return null;
}

/// كل إشعاراته من الأحدث. فتحها يقرؤها، وما كان جديدًا يبقى مميزًا حتى يعود إليها.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.active});

  /// التبويب معروض الآن: لا يُقرأ إشعار وصل وهو في تبويب آخر.
  final bool active;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final AppLifecycleListener _lifecycle;
  Notices? _notices;
  List<core.InboxItem>? _items;
  String? _next;
  AppError? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_notices != null) return;
    _notices = AppScope.of(context).notices..arrived.addListener(_refresh);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(NotificationsScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _refresh();
  }

  @override
  void dispose() {
    _notices?.arrived.removeListener(_refresh);
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() {
    if (widget.active) unawaited(_load());
  }

  Future<void> _load({String? before}) async {
    if (before != null) setState(() => _busy = true);
    try {
      final page = await _notices!.page(before: before);
      if (!mounted) return;
      setState(() {
        _items = [if (before != null) ...?_items, ...page.items];
        _next = page.next;
        _error = null;
      });
      if (page.unread > 0 && before == null) await _notices!.markRead();
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted && before != null) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = _items;
    if (items == null && _error == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(EduSpace.lg, EduSpace.xxl, EduSpace.lg, EduSpace.lg),
        children: [
          Semantics(
            header: true,
            child: Text(
              l.guardianNavNotices,
              style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
            ),
          ),
          const SizedBox(height: EduSpace.lg),
          if (_notices!.blocked) ...[
            EduCard(
              child: Text(l.guardianNoticesBlocked, style: const TextStyle(color: EduColors.warningStrong)),
            ),
            const SizedBox(height: EduSpace.lg),
          ],
          if (_error != null) ...[
            ErrorBanner(errorText(l, _error!)),
            const SizedBox(height: EduSpace.md),
            OutlinedButton(onPressed: _load, child: Text(l.actionRetry)),
            const SizedBox(height: EduSpace.lg),
          ],
          if (items != null && items.isEmpty)
            Text(l.guardianNoticesEmpty, style: const TextStyle(color: EduColors.textMuted)),
          for (final item in items ?? const <core.InboxItem>[]) ...[
            NoticeCard(item),
            const SizedBox(height: EduSpace.sm),
          ],
          if (_next != null)
            OutlinedButton(
              key: const Key('older-notices'),
              onPressed: _busy ? null : () => _load(before: _next),
              child: Text(l.guardianNoticesMore),
            ),
        ],
      ),
    );
  }
}

class NoticeCard extends StatelessWidget {
  const NoticeCard(this.item, {super.key});
  final core.InboxItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    return EduCard(
      onTap: noticeTarget(context, item),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedText(item.title, locale),
                  style: TextStyle(fontWeight: item.read ? EduFont.medium : EduFont.bold),
                ),
                Text(
                  localizedText(item.body, locale),
                  style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textNav),
                ),
                const SizedBox(height: EduSpace.xs),
                Text(
                  noticeWhen(l, item, locale),
                  style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
                ),
              ],
            ),
          ),
          if (!item.read)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: EduSpace.sm, top: 6),
              child: Semantics(
                label: l.guardianNoticesUnread,
                child: const CircleAvatar(radius: 4, backgroundColor: EduColors.primary),
              ),
            ),
        ],
      ),
    );
  }
}
