import 'package:edu_core_api/api.dart' as core;
import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/money.dart';
import 'attendance_screen.dart';
import 'documents_screen.dart';
import 'invoices_screen.dart';
import 'notifications_screen.dart';
import 'portal_screen.dart';
import 'results_screen.dart';
import 'settings_screen.dart';
import 'shell.dart';

class _HomeData {
  const _HomeData(
    this.me,
    this.children,
    this.invoices,
    this.today,
    this.latest,
    this.results,
    this.announcements,
    this.portals,
  );
  final core.MeResponse me;
  final List<sis.StudentItem> children;

  /// null: المدرسة بلا وحدة الرسوم، فلا بطاقة للمستحق.
  final sis.MyInvoices? invoices;

  /// null: المدرسة بلا وحدة الحضور.
  final sis.ChildrenToday? today;
  final List<core.InboxItem> latest;

  /// آخر نتيجة منشورة لكل ابن. من لا نتيجة له ليس فيها.
  final Map<String, sis.PublishedResult> results;
  final List<sis.Announcement> announcements;

  /// من فُتحت بوابة الطالب لصفه، أو له فيها حساب.
  final Set<String> portals;
}

/// إعلانات المدرسة الظاهرة اليوم لهذا الولي. مدرسة بلا وحدة التواصل: لا شيء.
Future<List<sis.Announcement>> loadAnnouncements(sis.ApiClient api) async {
  try {
    return await sis.GuardianApi(api).listMyAnnouncements() ?? const [];
  } on sis.ApiException catch (e) {
    if (e.code == 403) return const [];
    rethrow;
  }
}

/// الرئيسية: التحية باسم ولي الأمر، ومدرسته، والمستحق على الأسرة، وأبناؤه من إدارة الطلاب.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return LoadView<_HomeData>(
      refreshOnResume: true,
      refreshOn: scope.notices.arrived,
      load: () => scope.session.authed((c, s) async {
        final results = await Future.wait<Object?>([
          core.AuthApi(c).getMe(),
          sis.GuardianApi(s).listMyChildren(),
          loadMyInvoices(s),
          loadToday(s),
          core.NotificationsApi(c).listMyNotifications(limit: 3),
          loadAnnouncements(s),
        ]);
        final children = (results[1] as List<sis.StudentItem>?) ?? const <sis.StudentItem>[];
        final me = results[0]! as core.MeResponse;
        final published = await Future.wait(children.map((child) => loadResults(s, child.id)));
        final portals = me.features.contains('sis.student_portal')
            ? await Future.wait(children.map((child) => loadPortal(s, child.id)))
            : const <sis.PortalAccount?>[];
        return _HomeData(
          me,
          children,
          results[2] as sis.MyInvoices?,
          results[3] as sis.ChildrenToday?,
          (results[4] as core.Inbox?)?.items ?? const [],
          {for (final (i, child) in children.indexed) child.id: ?published[i]?.results.firstOrNull},
          results[5]! as List<sis.Announcement>,
          {
            for (final (i, account) in portals.indexed)
              if (account != null && (account.open || account.status != 'none')) children[i].id,
          },
        );
      }),
      builder: (context, data) => _Home(data: data),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.data});
  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final me = data.me;
    final marks = {for (final c in data.today?.children ?? const <sis.ChildToday>[]) c.studentId: c};
    // في العطلة لا حالة يوم تُنتظر، إلا إن داومت المدرسة وسجّلت
    final showsToday = data.today != null && (data.today!.isSchoolDay || marks.values.any((c) => c.status != null));
    final school = me.profile == null ? '' : localizedText(me.profile!.schoolName, locale);
    return ListView(
      padding: const EdgeInsets.fromLTRB(EduSpace.lg, EduSpace.xxl, EduSpace.lg, EduSpace.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateTime.now().hour < 12 ? l.guardianHomeMorning : l.guardianHomeEvening,
                    style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      localizedText(me.displayName, locale),
                      key: const Key('guardian-name'),
                      style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
                    ),
                  ),
                ],
              ),
            ),
            if (school.isNotEmpty)
              Container(
                key: const Key('school-chip'),
                constraints: const BoxConstraints(minHeight: EduSize.control, maxWidth: 150),
                padding: const EdgeInsets.symmetric(horizontal: EduSpace.md),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: EduColors.surface,
                  border: Border.all(color: EduColors.borderStrong),
                  borderRadius: BorderRadius.circular(EduRadius.pill),
                ),
                child: Text(
                  school,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: EduFont.sm),
                ),
              ),
            IconButton(
              key: const Key('open-settings'),
              tooltip: l.guardianNavSettings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
            ),
          ],
        ),
        const SizedBox(height: EduSpace.xl),
        if (data.invoices != null) ...[_DueCard(data.invoices!), const SizedBox(height: EduSpace.xl)],
        Semantics(
          header: true,
          child: Text(
            showsToday ? l.guardianHomeToday : l.guardianHomeChildren,
            style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
          ),
        ),
        const SizedBox(height: 10),
        if (!showsToday && data.today?.holiday != null) ...[
          Text(
            l.guardianHomeHoliday(localizedSisText(data.today!.holiday!, locale)),
            key: const Key('holiday'),
            style: const TextStyle(color: EduColors.textNav),
          ),
          const SizedBox(height: EduSpace.sm),
        ],
        if (data.children.isEmpty)
          EduCard(
            child: Text(l.guardianHomeNoChildren, style: const TextStyle(color: EduColors.textMuted)),
          )
        else
          for (final (i, child) in data.children.indexed) ...[
            if (i > 0) const SizedBox(height: EduSpace.sm),
            _ChildCard(
              index: i,
              student: child,
              today: showsToday ? marks[child.id] : null,
              result: data.results[child.id],
              documents: me.features.contains('sis.documents'),
              portal: data.portals.contains(child.id),
            ),
          ],
        if (data.announcements.isNotEmpty) ...[
          const SizedBox(height: EduSpace.xl),
          Semantics(
            header: true,
            child: Text(
              l.guardianAnnouncements,
              style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
            ),
          ),
          const SizedBox(height: EduSpace.sm),
          for (final a in data.announcements) ...[_AnnouncementCard(a), const SizedBox(height: EduSpace.sm)],
        ],
        if (data.latest.isNotEmpty) ...[
          const SizedBox(height: EduSpace.xl),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.guardianNoticesLatest,
                    style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
                  ),
                ),
              ),
              TextButton(onPressed: () => Shell.open(context, Shell.notifications), child: Text(l.guardianNoticesAll)),
            ],
          ),
          for (final item in data.latest) ...[NoticeCard(item), const SizedBox(height: EduSpace.sm)],
        ],
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard(this.item);
  final sis.Announcement item;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return EduCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(localizedSisText(item.title, locale), style: const TextStyle(fontWeight: EduFont.semibold)),
          Text(
            localizedSisText(item.text, locale),
            style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textNav, height: 1.7),
          ),
        ],
      ),
    );
  }
}

/// المستحق على الأسرة كلها، وأقرب استحقاق، وزر يفتح فاتورته.
class _DueCard extends StatelessWidget {
  const _DueCard(this.invoices);
  final sis.MyInvoices invoices;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final open = invoices.items.where((i) => i.outstanding > 0).toList()..sort((a, b) => a.dueOn.compareTo(b.dueOn));
    if (open.isEmpty) {
      return EduCard(
        child: Text(
          invoices.credit > 0
              ? '${l.guardianFeesNothingDue} ${l.guardianFeesCredit(money(invoices.credit))}'
              : l.guardianFeesNothingDue,
        ),
      );
    }
    final next = open.first;
    const soft = TextStyle(fontSize: EduFont.sm, color: Colors.white);
    return Container(
      key: const Key('due-card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: EduColors.primary, borderRadius: BorderRadius.circular(EduRadius.xl)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.guardianFeesDue, style: soft),
          Text(
            l.guardianFeesSar(money(invoices.outstanding)),
            style: const TextStyle(fontSize: EduFont.hero, fontWeight: EduFont.bold, color: Colors.white),
          ),
          Text(
            '${invoiceTitle(l, next.installmentSeq, opening: next.isOpeningBalance, isFinal: next.isFinal)} · ${dueText(l, next.dueOn, locale)}',
            style: soft,
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: EduColors.primaryStrong,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => openInvoice(context, next.id),
            child: Text(l.guardianFeesView),
          ),
        ],
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.index,
    required this.student,
    this.today,
    this.result,
    this.documents = false,
    this.portal = false,
  });
  final int index;
  final sis.StudentItem student;
  final sis.ChildToday? today;
  final sis.PublishedResult? result;
  final bool documents;
  final bool portal;

  // ألوان الصور الرمزية بالتناوب كما في لوحة الشاشات
  static const _avatars = [
    (EduColors.infoSoft, EduColors.info),
    (EduColors.primarySoft, EduColors.primaryStrong),
    (EduColors.warningSoft, EduColors.warningStrong),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = localizedSisText(student.legalName, Localizations.localeOf(context));
    final (background, foreground) = _avatars[index % _avatars.length];
    final active = student.status == 'enrolled';
    final grade = student.gradeName == null
        ? null
        : localizedSisText(student.gradeName!, Localizations.localeOf(context));
    final row = Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: EduSize.avatar / 2,
            backgroundColor: background,
            child: Text(
              name.isEmpty ? '' : name.characters.first,
              style: TextStyle(color: foreground, fontWeight: EduFont.bold),
            ),
          ),
        ),
        const SizedBox(width: EduSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: EduFont.semibold)),
              if (grade != null)
                Text(
                  student.sectionCode == null
                      ? l.guardianHomeNoSection(grade)
                      : l.guardianHomeGradeSection(grade, ltr(student.sectionCode!)),
                  style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textNav),
                ),
              Text(
                l.guardianHomeStudentNumber(ltr(student.studentNumber)),
                style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
              ),
            ],
          ),
        ),
        if (active && today != null)
          StatusPill.attendance(context, today!)
        else
          StatusPill(
            switch (student.status) {
              'enrolled' => l.guardianStatusActive,
              'withdrawn' => l.guardianStatusWithdrawn,
              'transferred_out' => l.guardianStatusTransferred,
              _ => l.guardianStatusGraduated,
            },
            background: active ? EduColors.successSoft : EduColors.warningSoft,
            foreground: active ? EduColors.success : EduColors.warningStrong,
          ),
      ],
    );
    if (result == null && !documents && !portal) return EduCard(child: row);
    final link = TextButton.styleFrom(alignment: AlignmentDirectional.centerStart, padding: EdgeInsets.zero);
    return EduCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          const Divider(height: EduSpace.lg, color: EduColors.divider),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: EduSpace.lg,
            children: [
              if (result != null)
                TextButton(
                  key: Key('results-${student.id}'),
                  style: link,
                  onPressed: () => openResults(context, student.id),
                  child: Text('${l.guardianNavResults}: ${resultTitle(l, result!.result)}'),
                ),
              if (documents)
                TextButton(
                  key: Key('documents-${student.id}'),
                  style: link,
                  onPressed: () => openDocuments(context, student.id),
                  child: Text(l.guardianNavDocuments),
                ),
              if (portal)
                TextButton(
                  key: Key('portal-${student.id}'),
                  style: link,
                  onPressed: () => openPortal(context, student.id, name.split(' ').first),
                  child: Text(l.guardianPortalLink),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
