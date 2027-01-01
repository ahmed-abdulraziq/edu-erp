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

/// وثائق ابن وطلباته، أو null لمدرسة بلا وحدة الوثائق (403).
Future<sis.ChildDocuments?> loadDocuments(sis.ApiClient api, String child) async {
  try {
    return await sis.GuardianApi(api).getMyChildDocuments(child);
  } on sis.ApiException catch (e) {
    if (e.code == 403) return null;
    rethrow;
  }
}

void openDocuments(BuildContext context, String child) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentsScreen(child: child)));

String documentTitle(AppLocalizations l, String kind) => switch (kind) {
  'result_notice' => l.docKindResultNotice,
  'transcript' => l.docKindTranscript,
  'enrollment' => l.docKindEnrollment,
  'conduct' => l.docKindConduct,
  _ => l.docKindStatement,
};

/// وثائق ابن كما في لوحة الشاشات: الجاهزة، ثم طلبات ولي الأمر، ثم طلب جديد.
class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key, required this.child});
  final String child;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _changed = ValueNotifier(0);

  @override
  void dispose() {
    _changed.dispose();
    super.dispose();
  }

  Future<void> _cancel(sis.DocumentRequestRow request) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.of(context).session.authed((_, s) => sis.GuardianApi(s).cancelDocumentRequest(request.id));
    } on AppError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(l, e))));
    }
    if (mounted) _changed.value++;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianNavDocuments)),
      body: SafeArea(
        child: LoadView<(sis.StudentItem?, sis.ChildDocuments, bool)>(
          refreshOnResume: true,
          refreshOn: Listenable.merge([scope.notices.arrived, _changed]),
          load: () => scope.session.authed((_, s) async {
            final results = await Future.wait<Object?>([
              sis.GuardianApi(s).listMyChildren(),
              loadDocuments(s, widget.child),
            ]);
            final children = results[0] as List<sis.StudentItem>? ?? const [];
            final documents = results[1] as sis.ChildDocuments?;
            return (
              children.where((c) => c.id == widget.child).firstOrNull,
              documents ?? sis.ChildDocuments(),
              documents != null,
            );
          }),
          builder: (context, data) {
            final (child, documents, available) = data;
            // ما صدر أو أُلغي طلبه لا ينتظر شيئًا. الجاهز في القائمة الأولى
            final requests = documents.requests.where((r) => r.status == 'open' || r.status == 'declined').toList();
            return ListView(
              padding: const EdgeInsets.all(EduSpace.lg),
              children: [
                if (child != null) ...[
                  Semantics(
                    header: true,
                    child: Text(
                      l.guardianDocsOf(localizedSisText(child.legalName, locale)),
                      style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
                    ),
                  ),
                  const SizedBox(height: EduSpace.md),
                ],
                _Section(
                  title: l.guardianDocsReady,
                  children: [
                    if (documents.documents.isEmpty)
                      Text(l.guardianDocsEmpty, style: const TextStyle(color: EduColors.textMuted)),
                    for (final d in documents.documents) _Ready(d),
                  ],
                ),
                if (requests.isNotEmpty) ...[
                  const SizedBox(height: EduSpace.md),
                  _Section(
                    title: l.guardianDocsRequests,
                    children: [for (final r in requests) _Waiting(r, onCancel: () => _cancel(r))],
                  ),
                ],
                if (available) ...[
                  const SizedBox(height: EduSpace.md),
                  _NewRequest(
                    child: widget.child,
                    // للسجل الأكاديمي نتيجة منشورة قبله
                    transcript: documents.results.isNotEmpty,
                    onSent: () => _changed.value++,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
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
        for (final c in children) ...[const Divider(height: EduSpace.xl, color: EduColors.divider), c],
      ],
    ),
  );
}

const _small = TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted, height: 1.6);

class _Ready extends StatelessWidget {
  const _Ready(this.document);
  final sis.DocumentRow document;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final d = document;
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(documentTitle(l, d.kind), style: const TextStyle(fontWeight: EduFont.medium)),
                Text('${ltr(d.number)} · ${longDate(d.issuedAt.toLocal(), locale, weekday: false)}', style: _small),
                if (d.addressedTo != null) Text(l.guardianDocsTo(d.addressedTo!), style: _small),
                if (d.status == 'superseded')
                  Text(l.docStatusSuperseded, style: _small.copyWith(color: EduColors.warning)),
              ],
            ),
          ),
        ),
        const SizedBox(width: EduSpace.sm),
        Semantics(
          label: '${l.guardianDocsOpen} ${ltr(d.number)}',
          button: true,
          excludeSemantics: true,
          child: OutlinedButton(
            key: Key('open-${d.id}'),
            onPressed: () =>
                openDocument(context, (s) async => (await sis.GuardianApi(s).getMyDocumentLink(d.id))?.path),
            child: Text(l.guardianDocsOpen),
          ),
        ),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting(this.request, {required this.onCancel});
  final sis.DocumentRequestRow request;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final r = request;
    final open = r.status == 'open';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(documentTitle(l, r.kind), style: const TextStyle(fontWeight: EduFont.medium)),
                  Text(
                    l.guardianDocsRequestedOn(longDate(r.createdAt.toLocal(), locale, weekday: false)),
                    style: _small,
                  ),
                ],
              ),
            ),
            StatusPill(
              open ? l.guardianDocsStatusOpen : l.guardianDocsStatusDeclined,
              background: open ? EduColors.infoSoft : EduColors.warningSoft,
              foreground: open ? EduColors.info : EduColors.warningStrong,
            ),
          ],
        ),
        if (!open && r.declineReason != null) Text(r.declineReason!, style: _small),
        if (open)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: Key('cancel-${r.id}'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: onCancel,
              child: Text(l.guardianDocsCancel),
            ),
          ),
      ],
    );
  }
}

class _NewRequest extends StatefulWidget {
  const _NewRequest({required this.child, required this.transcript, required this.onSent});
  final String child;
  final bool transcript;
  final VoidCallback onSent;

  @override
  State<_NewRequest> createState() => _NewRequestState();
}

class _NewRequestState extends State<_NewRequest> {
  final _to = TextEditingController();
  final _note = TextEditingController();
  String _kind = 'enrollment';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _to.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    try {
      await AppScope.of(context).session.authed(
        (_, s) => sis.GuardianApi(s).requestDocument(
          widget.child,
          sis.NewDocumentRequest(kind: _kind, addressedTo: text(_to), note: _kind == 'statement' ? text(_note) : null),
        ),
      );
      messenger.showSnackBar(SnackBar(content: Text(l.guardianDocsSent)));
      _to.clear();
      _note.clear();
      widget.onSent();
    } on AppError catch (e) {
      if (mounted) setState(() => _error = errorText(l, e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kinds = ['enrollment', 'conduct', if (widget.transcript) 'transcript', 'statement'];
    return EduCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l.guardianDocsNew, style: const TextStyle(fontWeight: EduFont.bold)),
          ),
          const SizedBox(height: EduSpace.md),
          for (final k in kinds) ...[
            Semantics(
              selected: k == _kind,
              child: OutlinedButton(
                key: Key('kind-$k'),
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: k == _kind ? EduColors.primarySoft : null,
                  foregroundColor: k == _kind ? EduColors.primaryStrong : EduColors.text,
                  side: BorderSide(
                    color: k == _kind ? EduColors.primary : EduColors.borderStrong,
                    width: k == _kind ? 2 : 1,
                  ),
                ),
                onPressed: () => setState(() => _kind = k),
                child: Text(documentTitle(l, k)),
              ),
            ),
            const SizedBox(height: EduSpace.sm),
          ],
          const SizedBox(height: EduSpace.xs),
          if (_kind == 'statement') ...[
            LabeledField(
              label: l.guardianDocsNote,
              child: Semantics(
                label: l.guardianDocsNote,
                child: TextField(
                  key: const Key('request-note'),
                  controller: _note,
                  maxLength: 500,
                  onChanged: (_) => setState(() {}),
                  minLines: 2,
                  maxLines: 4,
                ),
              ),
            ),
            const SizedBox(height: EduSpace.sm),
          ],
          LabeledField(
            label: l.guardianDocsAddressedTo,
            child: Semantics(
              label: l.guardianDocsAddressedTo,
              child: TextField(
                key: const Key('request-to'),
                controller: _to,
                maxLength: 120,
                decoration: InputDecoration(hintText: l.guardianDocsAnyone, counterText: ''),
              ),
            ),
          ),
          if (_error != null) ...[const SizedBox(height: EduSpace.sm), ErrorBanner(_error!)],
          const SizedBox(height: EduSpace.md),
          FilledButton(
            key: const Key('request-send'),
            onPressed: _busy || (_kind == 'statement' && _note.text.trim().isEmpty) ? null : _send,
            child: Text(l.guardianDocsSend),
          ),
        ],
      ),
    );
  }
}
