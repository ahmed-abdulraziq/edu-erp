import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/documents.dart';
import '../widgets/money.dart';
import 'documents_screen.dart';

/// نتائج ابن منشورة، أو null لمدرسة بلا وحدة النتائج (403).
Future<sis.StudentResults?> loadResults(sis.ApiClient api, String child) async {
  try {
    return await sis.GuardianApi(api).getMyChildResults(child);
  } on sis.ApiException catch (e) {
    if (e.code == 403) return null;
    rethrow;
  }
}

/// release: نتيجة بعينها، وإلا الأحدث.
void openResults(BuildContext context, String child, {String? release}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ResultsScreen(child: child, release: release),
  ),
);

String _term(AppLocalizations l, String code) =>
    RegExp(r'^T\d$').hasMatch(code) ? l.guardianResultsTerm(code.substring(1)) : ltr(code);

String resultTitle(AppLocalizations l, sis.ResultDetail result) => l.guardianResultsOf(switch (result.kind) {
  'mid' => l.resultKindMid,
  'second' => l.resultKindSecond,
  'carry' => l.resultKindCarry,
  _ => l.resultKindEnd,
}, _term(l, result.termCode));

String _letter(AppLocalizations l, String? letter) => switch (letter) {
  'A+' => l.letterAp,
  'A' => l.letterA,
  'B+' => l.letterBp,
  'B' => l.letterB,
  'C+' => l.letterCp,
  'C' => l.letterC,
  'D+' => l.letterDp,
  'D' => l.letterD,
  'E' => l.letterE,
  'F' => l.letterF,
  _ => '',
};

String _level(AppLocalizations l, String level) => switch (level) {
  'distinguished' => l.levelDistinguished,
  'advanced' => l.levelAdvanced,
  'proficient' => l.levelProficient,
  _ => l.levelNotMet,
};

/// 93.75 و90: بلا أصفار زائدة.
String _number(num value) => ltr(value == value.roundToDouble() ? value.toInt().toString() : value.toString());

/// نتيجة ابن كما في لوحة الشاشات: تبويب لكل نشر، والمعدل والسلوك والمواظبة، ثم المواد.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.child, this.release});
  final String child;
  final String? release;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late String? _release = widget.release;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianNavResults)),
      body: SafeArea(
        child: LoadView<(sis.StudentItem?, sis.StudentResults?, bool)>(
          refreshOnResume: true,
          refreshOn: scope.notices.arrived,
          load: () => scope.session.authed((_, s) async {
            final results = await Future.wait<Object?>([
              sis.GuardianApi(s).listMyChildren(),
              loadResults(s, widget.child),
              loadDocuments(s, widget.child),
            ]);
            final children = results[0] as List<sis.StudentItem>? ?? const [];
            return (
              children.where((c) => c.id == widget.child).firstOrNull,
              results[1] as sis.StudentResults?,
              results[2] != null,
            );
          }),
          builder: (context, data) {
            final (child, all, documents) = data;
            final results = all?.results ?? const <sis.PublishedResult>[];
            final shown = results.where((r) => r.releaseId == _release).firstOrNull ?? results.firstOrNull;
            return ListView(
              padding: const EdgeInsets.all(EduSpace.lg),
              children: [
                if (child != null)
                  Semantics(
                    header: true,
                    child: Text(
                      localizedSisText(child.legalName, locale),
                      style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
                    ),
                  ),
                if (shown == null) ...[
                  const SizedBox(height: EduSpace.md),
                  Text(l.guardianResultsEmpty, style: const TextStyle(color: EduColors.textMuted)),
                ] else ...[
                  Text(
                    '${localizedSisText(shown.result.grade, locale)} / ${ltr(shown.result.section)} · ${ltr(shown.academicYear)}',
                    style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                  ),
                  const SizedBox(height: EduSpace.lg),
                  if (results.length > 1) ...[
                    Wrap(
                      spacing: EduSpace.sm,
                      runSpacing: EduSpace.xs,
                      children: [
                        for (final r in results)
                          ChoiceChip(
                            key: Key('release-${r.result.kind}-${r.result.termCode}'),
                            label: Text(resultTitle(l, r.result)),
                            selected: r == shown,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) => setState(() => _release = r.releaseId),
                          ),
                      ],
                    ),
                    const SizedBox(height: EduSpace.lg),
                  ],
                  if (all!.cumulative?.value != null || all.volunteer != null) ...[
                    _Cumulative(all),
                    const SizedBox(height: EduSpace.md),
                  ],
                  _Result(shown),
                  if (documents) ...[
                    const SizedBox(height: EduSpace.lg),
                    OutlinedButton.icon(
                      key: const Key('result-pdf'),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      onPressed: () => openDocument(
                        context,
                        (s) async => (await sis.GuardianApi(s).openResultNotice(widget.child, shown.releaseId))?.path,
                      ),
                      label: Text(l.guardianResultsPdf),
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// الثانوي وحده: المعدل التراكمي، وساعات التطوع خارجه.
class _Cumulative extends StatelessWidget {
  const _Cumulative(this.results);
  final sis.StudentResults results;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (average, volunteer) = (results.cumulative, results.volunteer);
    const muted = TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted, height: 1.7);
    return EduCard(
      child: Column(
        key: const Key('cumulative'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (average?.value != null) ...[
            MergeSemantics(
              child: Row(
                children: [
                  Expanded(child: Text(l.guardianResultsCumulative)),
                  Text(
                    _number(average!.value!),
                    style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
                  ),
                ],
              ),
            ),
            if (!average.complete) Text(l.guardianResultsCumulativeSoFar, style: muted),
          ],
          if (volunteer != null) Text(l.guardianResultsVolunteer(_number(volunteer.hours)), style: muted),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.published);
  final sis.PublishedResult published;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final result = published.result;
    const muted = TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted, height: 1.7);
    final note = switch (result.outcome) {
      'retake' => l.guardianResultsRetake,
      'carry' || 'promoted' => l.guardianResultsCarry,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.average != null) ...[_Average(result), const SizedBox(height: EduSpace.md)],
        if (result.average == null && result.kind != 'mid' && result.outcome != 'in_progress') ...[
          EduCard(
            child: Text(_outcome(l, result.outcome), style: const TextStyle(fontWeight: EduFont.semibold)),
          ),
          const SizedBox(height: EduSpace.md),
        ],
        if (note != null) ...[
          Container(
            padding: const EdgeInsets.all(EduSpace.md),
            decoration: BoxDecoration(color: EduColors.warningSoft, borderRadius: BorderRadius.circular(EduRadius.md)),
            child: Text(note, style: const TextStyle(color: EduColors.warningStrong, height: 1.6)),
          ),
          const SizedBox(height: EduSpace.md),
        ],
        EduCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(l.guardianResultsSubjects, style: const TextStyle(fontWeight: EduFont.bold)),
              ),
              for (final line in result.subjects) ...[
                const Divider(height: EduSpace.xl, color: EduColors.divider),
                _Subject(line, result),
              ],
            ],
          ),
        ),
        if (result.conductNote != null) ...[
          const SizedBox(height: EduSpace.md),
          EduCard(child: Text(result.conductNote!)),
        ],
        const SizedBox(height: EduSpace.md),
        Text(
          [
            if (published.corrected) l.resultCorrected,
            if (result.hasAverage && !result.yearComplete)
              result.basis == 'year' ? l.resultBasisYear : l.resultBasisTerm,
            l.resultOfficial,
            longDate(published.publishedAt.toLocal(), locale, weekday: false),
          ].join(' '),
          style: muted,
        ),
      ],
    );
  }
}

String _outcome(AppLocalizations l, String outcome) => switch (outcome) {
  'passed' => l.resultOutcomePassed,
  'promoted' => l.resultOutcomePromoted,
  'repeat' => l.resultOutcomeRepeat,
  'retake' => l.resultOutcomeRetake,
  'carry' => l.resultOutcomeCarry,
  _ => l.resultOutcomeInProgress,
};

/// بطاقة المعدل. ونتيجة آخر العام معها معدل العام والحكم.
class _Average extends StatelessWidget {
  const _Average(this.result);
  final sis.ResultDetail result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const soft = TextStyle(fontSize: EduFont.sm, color: Colors.white, height: 1.7);
    return Container(
      key: const Key('average-card'),
      padding: const EdgeInsets.all(EduSpace.lg),
      decoration: BoxDecoration(color: EduColors.primary, borderRadius: BorderRadius.circular(EduRadius.xl)),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.resultAverageTerm(_term(l, result.termCode)), style: soft),
                  Text(
                    _number(result.average!),
                    style: const TextStyle(fontSize: EduFont.hero, fontWeight: EduFont.bold, color: Colors.white),
                  ),
                  if (result.outcome != 'in_progress') Text(_outcome(l, result.outcome), style: soft),
                ],
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.yearAverage != null)
                Text('${l.resultAverageYear} ${_number(result.yearAverage!)}', style: soft),
              if (result.conduct != null) Text('${l.resultConduct} ${_number(result.conduct!)}', style: soft),
              if (result.attendance != null) Text('${l.resultAttendance} ${_number(result.attendance!)}', style: soft),
            ],
          ),
        ],
      ),
    );
  }
}

class _Subject extends StatelessWidget {
  const _Subject(this.line, this.result);
  final sis.ResultLine line;
  final sis.ResultDetail result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    const small = TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted, height: 1.6);
    final failed = line.mark != null && line.mark! < result.passMark;
    String absence(String a) => a == 'excused' ? l.resultAbsentExcused : l.resultAbsentAbsent;
    String part(sis.ResultPart p) {
      final name = p.name != null
          ? localizedSisText(p.name!, locale)
          : switch (p.code) {
              'tasks' => l.resultPartTasks,
              'tests' => l.resultPartTests,
              _ => l.resultPartFinal,
            };
      return p.absence != null
          ? '$name: ${absence(p.absence!)}'
          : l.guardianResultsPart(_number(p.max), name, p.score == null ? '—' : _number(p.score!));
    }

    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(localizedSisText(line.subject, locale), style: const TextStyle(fontWeight: EduFont.medium)),
                // كل جزء في سطره كاملًا أو بجانب غيره: لا ينفصل الاسم عن درجته
                Wrap(
                  spacing: EduSpace.md,
                  children: [for (final p in line.parts) Text(part(p), style: small)],
                ),
                if (line.note != null) Text(line.note!, style: small),
                if ((line.yearMark != null || line.status == 'failed') && line.terms.length > 1)
                  Text(
                    [
                      for (final t in line.terms) '${_term(l, t.termCode)}: ${t.mark == null ? '—' : ltr('${t.mark}')}',
                      if (line.yearMark != null) l.resultYearMark(ltr('${line.yearMark}')),
                    ].join(' · '),
                    style: small,
                  ),
                if (line.status == 'failed') Text(l.resultNotPassed, style: small.copyWith(color: EduColors.danger)),
                if (result.hasAverage && !line.inAverage && line.level == null) Text(l.resultExcluded, style: small),
                for (final r in line.retakes)
                  Text(
                    r.outOf == 100
                        ? l.resultRetakeWhole(_term(l, r.termCode))
                        : l.resultRetakeFrom(_number(r.kept), ltr('${r.outOf}'), _term(l, r.termCode)),
                    style: small.copyWith(color: EduColors.warning),
                  ),
              ],
            ),
          ),
          const SizedBox(width: EduSpace.sm),
          if (line.level != null)
            Text(_level(l, line.level!), style: const TextStyle(fontWeight: EduFont.semibold))
          else if (line.mark != null) ...[
            Text(
              ltr('${line.mark}'),
              style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
            ),
            const SizedBox(width: EduSpace.md),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: failed ? EduColors.dangerSoft : EduColors.primarySoft,
                borderRadius: BorderRadius.circular(EduRadius.sm),
              ),
              child: Text(
                _letter(l, line.grade),
                style: TextStyle(fontWeight: EduFont.bold, color: failed ? EduColors.danger : EduColors.primaryStrong),
              ),
            ),
          ] else if (line.absence != null)
            Text(
              absence(line.absence!),
              style: const TextStyle(fontSize: EduFont.sm, color: EduColors.danger),
            ),
        ],
      ),
    );
  }
}
