import 'package:edu_sis_api/api.dart' as sis;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/money.dart';

/// حالة الأبناء اليوم، أو null لمدرسة بلا وحدة الحضور (403).
Future<sis.ChildrenToday?> loadToday(sis.ApiClient api) async {
  try {
    return await sis.GuardianApi(api).getMyChildrenToday();
  } on sis.ApiException catch (e) {
    if (e.code == 403) return null;
    rethrow;
  }
}

/// الحالة بصيغة الابن أو الابنة.
String attendanceText(AppLocalizations l, String status, String gender, [int? minutes]) {
  final female = gender == 'female';
  final text = switch (status) {
    'present' => female ? l.attendPresentF : l.attendPresentM,
    'absent' => female ? l.attendAbsentF : l.attendAbsentM,
    'late' => female ? l.attendLateF : l.attendLateM,
    _ => female ? l.attendExcusedF : l.attendExcusedM,
  };
  return status == 'late' && minutes != null ? l.attendLateBy(ltr('$minutes'), text) : text;
}

(Color, Color) attendanceColors(String? status) => switch (status) {
  'present' => (EduColors.successSoft, EduColors.success),
  'absent' => (EduColors.dangerSoft, EduColors.danger),
  'late' => (EduColors.warningSoft, EduColors.warningStrong),
  'excused' => (EduColors.infoSoft, EduColors.info),
  _ => (EduColors.divider, EduColors.textMuted),
};

/// حالة قصيرة في كبسولة ملونة.
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key, required this.background, required this.foreground});

  /// حالة اليوم ووقت تسجيلها: «حاضرة 07:05».
  factory StatusPill.attendance(BuildContext context, sis.ChildToday today) {
    final l = AppLocalizations.of(context);
    final (background, foreground) = attendanceColors(today.status);
    final text = today.status == null
        ? l.guardianHomeNotRecorded
        : today.recordedAt == null || today.status == 'late'
        ? attendanceText(l, today.status!, today.gender, today.minutesLate)
        : l.guardianAttendAt(
            attendanceText(l, today.status!, today.gender),
            ltr(DateFormat('HH:mm', 'en').format(today.recordedAt!.toLocal())),
          );
    return StatusPill(text, key: Key('today-${today.studentId}'), background: background, foreground: foreground);
  }

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: EduSpace.xs),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(EduRadius.pill)),
    child: Text(
      text,
      style: TextStyle(fontSize: EduFont.xs, color: foreground),
    ),
  );
}

/// حضور كل ابن: أعداد الفصل، ثم أيامه من الأحدث.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String? _child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final session = AppScope.of(context).session;
    return LoadView<List<(sis.StudentItem, sis.StudentAttendance)>>(
      refreshOnResume: true,
      refreshOn: AppScope.of(context).notices.arrived,
      load: () => session.authed((_, s) async {
        final api = sis.GuardianApi(s);
        if (await loadToday(s) == null) return const [];
        final children = await api.listMyChildren() ?? const <sis.StudentItem>[];
        final days = await Future.wait(children.map((c) => api.getMyChildAttendance(c.id)));
        return [for (final (i, c) in children.indexed) (c, days[i]!)];
      }),
      builder: (context, children) {
        final selected = children.where((c) => c.$1.id == _child).firstOrNull ?? children.firstOrNull;
        return ListView(
          padding: const EdgeInsets.fromLTRB(EduSpace.lg, EduSpace.xxl, EduSpace.lg, EduSpace.lg),
          children: [
            Semantics(
              header: true,
              child: Text(
                l.guardianNavAttendance,
                style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
              ),
            ),
            const SizedBox(height: EduSpace.lg),
            if (selected == null) Text(l.guardianAttendEmpty, style: const TextStyle(color: EduColors.textMuted)),
            if (children.length > 1) ...[
              Wrap(
                spacing: EduSpace.sm,
                runSpacing: EduSpace.xs,
                children: [
                  for (final (child, _) in children)
                    ChoiceChip(
                      label: Text(localizedSisText(child.legalName, locale)),
                      selected: child.id == selected!.$1.id,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) => setState(() => _child = child.id),
                    ),
                ],
              ),
              const SizedBox(height: EduSpace.lg),
            ],
            if (selected != null) ..._details(l, locale, selected.$1, selected.$2, single: children.length == 1),
          ],
        );
      },
    );
  }

  List<Widget> _details(
    AppLocalizations l,
    Locale locale,
    sis.StudentItem child,
    sis.StudentAttendance data, {
    required bool single,
  }) {
    final counts = data.counts;
    return [
      EduCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                if (single) localizedSisText(child.legalName, locale),
                data.termCode == null ? l.guardianAttendRecent : l.guardianAttendTerm,
              ].join(' · '),
              style: const TextStyle(fontWeight: EduFont.semibold),
            ),
            const SizedBox(height: EduSpace.md),
            if (counts.days == 0)
              Text(l.guardianAttendEmpty, style: const TextStyle(color: EduColors.textMuted))
            else ...[
              Row(
                key: const Key('attendance-counts'),
                children: [
                  for (final (status, count) in [
                    ('present', counts.present),
                    ('absent', counts.absent),
                    ('late', counts.late_),
                    ('excused', counts.excused),
                  ])
                    Expanded(
                      child: MergeSemantics(
                        child: Column(
                          children: [
                            Text(
                              '$count',
                              style: TextStyle(
                                fontSize: EduFont.h2,
                                fontWeight: EduFont.bold,
                                color: count == 0 || status == 'present' ? EduColors.text : attendanceColors(status).$2,
                              ),
                            ),
                            Text(
                              attendanceText(l, status, data.gender),
                              style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: EduSpace.md),
              Text(
                l.guardianAttendDays(ltr('${counts.days}')),
                style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
              ),
            ],
          ],
        ),
      ),
      if (data.days.isNotEmpty) ...[
        const SizedBox(height: EduSpace.xl),
        Semantics(
          header: true,
          child: Text(
            l.guardianAttendLog,
            style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
          ),
        ),
        const SizedBox(height: 10),
        for (final day in data.days) ...[
          EduCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(longDate(day.date, locale)),
                      Text(
                        localizedSisText(day.hijri, locale),
                        style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  attendanceText(l, day.status, data.gender, day.minutesLate),
                  background: attendanceColors(day.status).$1,
                  foreground: attendanceColors(day.status).$2,
                ),
              ],
            ),
          ),
          const SizedBox(height: EduSpace.sm),
        ],
        Text(
          l.guardianAttendContact,
          style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
        ),
      ],
    ];
  }
}
