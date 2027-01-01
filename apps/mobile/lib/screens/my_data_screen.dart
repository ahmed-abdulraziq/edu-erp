import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/documents.dart';
import '../widgets/money.dart';
import 'attendance_screen.dart';

const _small = TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted, height: 1.6);

String _field(AppLocalizations l, String field) => switch (field) {
  'legal_name' => l.guardianDataFieldLegalName,
  'birth_date' => l.guardianDataFieldBirthDate,
  'gender' => l.guardianDataFieldGender,
  'nationality' => l.guardianDataFieldNationality,
  'id_number' => l.guardianDataFieldIdNumber,
  'contact' => l.guardianDataFieldContact,
  _ => l.guardianDataFieldOther,
};

String _kind(AppLocalizations l, String kind) => switch (kind) {
  'access' => l.guardianDataAccess,
  'correction' => l.guardianDataCorrection,
  _ => l.guardianDataErasure,
};

/// حق ولي الأمر في بياناته وبيانات ابنه القاصر: نسخة، وتصحيح، وحذف، وما صار في كل طلب.
class MyDataScreen extends StatefulWidget {
  const MyDataScreen({super.key});

  @override
  State<MyDataScreen> createState() => _MyDataScreenState();
}

class _MyDataScreenState extends State<MyDataScreen> {
  final _changed = ValueNotifier(0);

  @override
  void dispose() {
    _changed.dispose();
    super.dispose();
  }

  Future<void> _ask(String kind, List<sis.DataSubject> subjects) async {
    final sent = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => DataRequestScreen(kind: kind, subjects: subjects),
      ),
    );
    if ((sent ?? false) && mounted) _changed.value++;
  }

  Future<void> _cancel(sis.DataRequestRow request) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).session.authed((_, s) => sis.GuardianApi(s).cancelMyDataRequest(request.id));
    } on AppError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(l, e))));
    }
    if (mounted) _changed.value++;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianDataTitle)),
      body: SafeArea(
        child: LoadView<sis.MyDataRequests>(
          refreshOnResume: true,
          refreshOn: Listenable.merge([scope.notices.arrived, _changed]),
          load: () => scope.session.authed(
            (_, s) async => await sis.GuardianApi(s).listMyDataRequests() ?? sis.MyDataRequests(),
          ),
          builder: (context, data) => ListView(
            padding: const EdgeInsets.all(EduSpace.lg),
            children: [
              _Section(
                title: l.guardianDataAsk,
                note: l.guardianDataAskNote,
                children: [
                  for (final (kind, note) in [
                    ('access', l.guardianDataAccessNote),
                    ('correction', l.guardianDataCorrectionNote),
                    ('erasure', l.guardianDataErasureNote),
                  ])
                    _Choice(
                      key: Key('ask-$kind'),
                      title: _kind(l, kind),
                      note: note,
                      onTap: () => _ask(kind, data.subjects),
                    ),
                ],
              ),
              const SizedBox(height: EduSpace.md),
              _Section(
                title: l.guardianDataMine,
                children: [
                  if (data.requests.isEmpty) Text(l.guardianDataNone, style: _small),
                  for (final r in data.requests) _Mine(r, onCancel: () => _cancel(r)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.note});
  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => EduCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: const TextStyle(fontWeight: EduFont.bold)),
        ),
        if (note != null) Text(note!, style: _small),
        for (final c in children) ...[const Divider(height: EduSpace.xl, color: EduColors.divider), c],
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({super.key, required this.title, required this.note, required this.onTap});
  final String title;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: EduFont.medium)),
                  Text(note, style: _small),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, size: 18, color: EduColors.textMuted),
          ],
        ),
      ),
    ),
  );
}

class _Mine extends StatelessWidget {
  const _Mine(this.request, {required this.onCancel});
  final sis.DataRequestRow request;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final r = request;
    String day(DateTime d) => longDate(d, locale, weekday: false);
    final open = r.status == 'open';
    final ready = r.kind == 'access' && r.status == 'done' && r.fileUntil != null;
    final kind = r.field == null ? _kind(l, r.kind) : l.guardianDataCorrectOf(_field(l, r.field!));
    final title = r.studentId == null
        ? l.guardianDataOfMe(kind)
        : r.studentName == null
        ? kind
        : l.guardianDataOfChild(kind, localizedSisText(r.studentName!, locale));
    final lines = [
      if (open && r.extended) l.guardianDataExtended(day(r.dueOn), r.extensionReason ?? ''),
      if (open && !r.extended) l.guardianDataAnswerBy(day(r.dueOn)),
      if (ready) l.guardianDataReady(day(r.fileUntil!.toLocal())),
      if (r.kind == 'access' && r.status == 'done' && !ready) l.guardianDataExpired,
      if (r.answer != null) l.guardianDataAnswered(r.answer!),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: EduFont.medium)),
                    for (final line in lines) Text(line, style: _small),
                  ],
                ),
              ),
            ),
            const SizedBox(width: EduSpace.sm),
            if (ready)
              FilledButton(
                key: Key('download-${r.id}'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () =>
                    openDocument(context, (s) async => (await sis.GuardianApi(s).openMyDataFile(r.id))?.path),
                child: Text(l.guardianDataDownload),
              )
            else
              StatusPill(
                open
                    ? l.guardianDataReview
                    : r.status == 'refused'
                    ? l.guardianDataRefused
                    : l.guardianDataDone,
                background: open
                    ? EduColors.warningSoft
                    : r.status == 'refused'
                    ? EduColors.divider
                    : EduColors.successSoft,
                foreground: open
                    ? EduColors.warningStrong
                    : r.status == 'refused'
                    ? EduColors.textMuted
                    : EduColors.success,
              ),
          ],
        ),
        if (open)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: Key('cancel-${r.id}'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: onCancel,
              child: Text(l.guardianDataCancel),
            ),
          ),
      ],
    );
  }
}

/// طلب جديد: عن من، وماذا يُصحح إن كان تصحيحًا، وما الذي يبقى إن كان حذفًا.
class DataRequestScreen extends StatefulWidget {
  const DataRequestScreen({super.key, required this.kind, required this.subjects});
  final String kind;
  final List<sis.DataSubject> subjects;

  @override
  State<DataRequestScreen> createState() => _DataRequestScreenState();
}

class _DataRequestScreenState extends State<DataRequestScreen> {
  final _value = TextEditingController();
  final _note = TextEditingController();
  late sis.DataSubject? _about;
  String _what = 'legal_name';
  bool _busy = false;
  String? _error;

  /// نفسه، وأبناؤه القُصّر. من بلغ 18 يطلب بنفسه.
  late final List<sis.DataSubject> _allowed = [
    for (final s in widget.subjects)
      if (s.studentId == null || !s.adult) s,
  ];

  @override
  void initState() {
    super.initState();
    // أول ابن قبل نفسه: أغلب الطلبات عن الأبناء
    _about = _allowed.where((s) => s.studentId != null).firstOrNull ?? _allowed.firstOrNull;
  }

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  List<String> get _fields => _about?.studentId == null
      ? const ['legal_name', 'contact', 'other']
      : const ['legal_name', 'birth_date', 'gender', 'nationality', 'id_number', 'other'];

  void _choose(VoidCallback change) => setState(() {
    change();
    if (!_fields.contains(_what)) _what = _fields.first;
    _value.clear();
    _error = null;
  });

  Future<void> _pickDate() async {
    final day = await showDatePicker(
      context: context,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      initialDate: _about?.birthDate ?? DateTime(2015),
    );
    if (day != null && mounted) setState(() => _value.text = _iso(day));
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final correction = widget.kind == 'correction';
    try {
      final saved = await AppScope.of(context).session.authed(
        (_, s) => sis.GuardianApi(s).createMyDataRequest(
          sis.NewDataRequest(
            kind: widget.kind,
            studentId: _about?.studentId,
            field: correction ? _what : null,
            proposed: correction ? text(_value) : null,
            proposedEn: null,
            note: text(_note),
          ),
        ),
      );
      messenger.showSnackBar(
        SnackBar(content: Text(l.guardianDataSent(longDate(saved!.dueOn, locale, weekday: false)))),
      );
      navigator.pop(true);
    } on AppError catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = errorText(l, e);
        });
      }
    }
  }

  String? _current(AppLocalizations l, Locale locale) => switch (_what) {
    'legal_name' => _about == null ? null : localizedSisText(_about!.name, locale),
    'birth_date' => _about?.birthDate == null ? null : longDate(_about!.birthDate!, locale, weekday: false),
    'gender' => _about?.gender == null ? null : (_about!.gender == 'male' ? l.guardianDataMale : l.guardianDataFemale),
    'nationality' => _about?.nationality,
    'id_number' => _about?.idNumber == null ? null : ltr(_about!.idNumber!),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final about = _about;
    final correction = widget.kind == 'correction';
    final current = _current(l, locale);
    final ready = about != null && (!correction || _value.text.trim().isNotEmpty);
    return Scaffold(
      appBar: AppBar(title: Text(_kind(l, widget.kind))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(EduSpace.lg),
          children: [
            EduCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Pick(
                    label: l.guardianDataAbout,
                    options: [
                      for (final (i, s) in _allowed.indexed)
                        (
                          key: 'about-$i',
                          label: s.studentId == null ? l.guardianDataMe : localizedSisText(s.name, locale),
                          chosen: s == about,
                          onTap: () => _choose(() => _about = s),
                        ),
                    ],
                  ),
                  for (final s in widget.subjects)
                    if (s.studentId != null && s.adult)
                      Text(l.guardianDataAdult(localizedSisText(s.name, locale)), style: _small),
                  if (correction) ...[
                    const SizedBox(height: EduSpace.lg),
                    _Pick(
                      label: l.guardianDataWhat,
                      options: [
                        for (final f in _fields)
                          (
                            key: 'field-$f',
                            label: _field(l, f),
                            chosen: f == _what,
                            onTap: () => _choose(() => _what = f),
                          ),
                      ],
                    ),
                    const SizedBox(height: EduSpace.lg),
                    if (current != null) Text(l.guardianDataNow(current), style: _small),
                    const SizedBox(height: EduSpace.sm),
                    if (_what == 'birth_date')
                      OutlinedButton.icon(
                        key: const Key('pick-date'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined, size: 18),
                        label: Text(
                          _value.text.isEmpty
                              ? l.guardianDataPickDate
                              : longDate(DateTime.parse(_value.text), locale, weekday: false),
                        ),
                      )
                    else if (_what == 'gender')
                      _Pick(
                        label: l.guardianDataProposed,
                        options: [
                          for (final (v, label) in [('male', l.guardianDataMale), ('female', l.guardianDataFemale)])
                            (
                              key: 'gender-$v',
                              label: label,
                              chosen: _value.text == v,
                              onTap: () => setState(() => _value.text = v),
                            ),
                        ],
                      )
                    else
                      LabeledField(
                        label: l.guardianDataProposed,
                        child: Semantics(
                          label: l.guardianDataProposed,
                          child: TextField(
                            key: const Key('proposed'),
                            controller: _value,
                            maxLength: 200,
                            textDirection: _what == 'legal_name' || _what == 'other' ? null : TextDirection.ltr,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: EduSpace.md),
                  LabeledField(
                    label: l.guardianDataNote,
                    child: Semantics(
                      label: l.guardianDataNote,
                      child: TextField(
                        key: const Key('note'),
                        controller: _note,
                        maxLength: 500,
                        maxLines: 3,
                        minLines: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: EduSpace.md),
                  Text(switch (widget.kind) {
                    'access' => l.guardianDataAccessNote,
                    'correction' => l.guardianDataCorrectionHow,
                    _ =>
                      about?.studentId == null
                          ? l.guardianDataEraseMe
                          : about!.enrolled
                          ? l.guardianDataEraseEnrolled
                          : l.guardianDataEraseLeft,
                  }, style: _small),
                  if (_error != null) ...[const SizedBox(height: EduSpace.md), ErrorBanner(_error!)],
                  const SizedBox(height: EduSpace.lg),
                  FilledButton(
                    key: const Key('send'),
                    onPressed: _busy || !ready ? null : _send,
                    child: Text(l.guardianDataSend),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Option = ({String key, String label, bool chosen, VoidCallback onTap});

/// اختيار واحد من قائمة قصيرة، بخيارات تُرى كلها.
class _Pick extends StatelessWidget {
  const _Pick({required this.label, required this.options});
  final String label;
  final List<_Option> options;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: EduFont.medium)),
      const SizedBox(height: EduSpace.sm),
      Wrap(
        spacing: EduSpace.sm,
        runSpacing: EduSpace.sm,
        children: [
          for (final o in options)
            Semantics(
              selected: o.chosen,
              child: OutlinedButton(
                key: Key(o.key),
                style: OutlinedButton.styleFrom(
                  backgroundColor: o.chosen ? EduColors.primarySoft : null,
                  foregroundColor: o.chosen ? EduColors.primaryStrong : EduColors.text,
                  side: BorderSide(
                    color: o.chosen ? EduColors.primary : EduColors.borderStrong,
                    width: o.chosen ? 2 : 1,
                  ),
                ),
                onPressed: o.onTap,
                child: Text(o.label),
              ),
            ),
        ],
      ),
    ],
  );
}
