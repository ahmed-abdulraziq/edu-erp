import 'package:edu_sis_api/api.dart' as sis;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/money.dart';

/// حساب ابن في بوابة الطالب، أو null لمدرسة بلا البوابة (403).
Future<sis.PortalAccount?> loadPortal(sis.ApiClient api, String child) async {
  try {
    return await sis.GuardianApi(api).getMyChildPortalAccount(child);
  } on sis.ApiException catch (e) {
    if (e.code == 403) return null;
    rethrow;
  }
}

void openPortal(BuildContext context, String child, String name) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => PortalScreen(child: child, name: name),
  ),
);

const _small = TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted, height: 1.7);

/// ولي الأمر ينشئ حساب ابنه بموافقته، ويعطيه رمز أول دخول، ويصدر غيره إن نسي، ويوقفه.
class PortalScreen extends StatefulWidget {
  const PortalScreen({super.key, required this.child, required this.name});
  final String child;
  final String name;

  @override
  State<PortalScreen> createState() => _PortalScreenState();
}

class _PortalScreenState extends State<PortalScreen> {
  final _changed = ValueNotifier(0);
  bool _consent = false;
  bool _busy = false;
  String? _error;

  /// يُعرض هذه المرة وحدها، ولا يُحفظ على الجهاز.
  sis.PortalCode? _code;

  @override
  void dispose() {
    _changed.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(sis.GuardianApi api) call) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).session.authed((_, s) => call(sis.GuardianApi(s)));
    } on AppError catch (e) {
      if (mounted) setState(() => _error = errorText(l, e));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _changed.value++; // ومع الخطأ أيضًا: ربما أوقفته المدرسة أو أغلقت البوابة
  }

  Future<void> _issue() => _run((api) async {
    final code = await api.issueMyChildPortalCode(widget.child, sis.PortalConsentRequest(consent: true));
    if (mounted) setState(() => _code = code);
  });

  Future<void> _stop() async {
    final l = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.guardianPortalStopAsk(widget.name)),
        content: Text(l.guardianPortalStopNote),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.actionCancel)),
          TextButton(
            key: const Key('portal-stop-confirm'),
            style: TextButton.styleFrom(foregroundColor: EduColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.guardianPortalStop),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _run((api) async {
      await api.stopMyChildPortalAccount(widget.child);
      if (!mounted) return;
      setState(() {
        _code = null;
        _consent = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final session = AppScope.of(context).session;
    String day(DateTime at) => longDate(at.toLocal(), locale, weekday: false);
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianPortalOf(widget.name)), backgroundColor: EduColors.surface),
      body: SafeArea(
        child: LoadView<(sis.PortalAccount?,)>(
          refreshOnResume: true,
          refreshOn: _changed,
          load: () => session.authed((_, s) async => (await loadPortal(s, widget.child),)),
          builder: (context, data) {
            final account = data.$1;
            final active = account?.status == 'active';
            final open = account?.open ?? false;
            return ListView(
              padding: const EdgeInsets.all(EduSpace.lg),
              children: [
                if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: EduSpace.md)],
                if (account != null && account.stoppedBySchool)
                  _Part(title: l.guardianPortalStopped, note: l.guardianPortalStoppedBySchool)
                else if (!open && !active)
                  _Part(title: l.guardianPortalLink, note: l.guardianPortalClosed)
                else if (!active)
                  _Part(
                    title: l.guardianPortalCreate(widget.name),
                    note: l.guardianPortalWhat,
                    children: [
                      if (account!.stoppedAt != null)
                        Text(l.guardianPortalStoppedNote(day(account.stoppedAt!)), style: _small),
                      CheckboxListTile(
                        key: const Key('portal-consent'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(l.guardianPortalConsent, style: const TextStyle(fontSize: EduFont.md)),
                        value: _consent,
                        onChanged: (v) => setState(() => _consent = v ?? false),
                      ),
                      FilledButton(
                        key: const Key('portal-create'),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: _consent && !_busy ? _issue : null,
                        child: Text(l.guardianPortalCreateButton),
                      ),
                    ],
                  )
                else ...[
                  if (_code case final code?)
                    _First(code: code, note: l.guardianPortalFirstNote(day(code.expiresAt)))
                  else
                    _Part(
                      title: l.guardianPortalActive,
                      note: account!.consentedAt == null
                          ? l.guardianPortalWhat
                          : '${l.guardianPortalActiveNote(day(account.consentedAt!))} ${l.guardianPortalWhat}',
                      children: [_Row(l.guardianPortalUsername, account.username ?? '')],
                    ),
                  const SizedBox(height: EduSpace.md),
                  _Part(
                    title: l.guardianPortalForgot,
                    note: open ? l.guardianPortalForgotNote : l.guardianPortalClosed,
                    children: [
                      if (open)
                        OutlinedButton(
                          key: const Key('portal-new-code'),
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                          onPressed: _busy ? null : _issue,
                          child: Text(l.guardianPortalNewCode),
                        ),
                      const SizedBox(height: EduSpace.md),
                      OutlinedButton(
                        key: const Key('portal-stop'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: EduColors.danger,
                        ),
                        onPressed: _busy ? null : _stop,
                        child: Text(l.guardianPortalStop),
                      ),
                    ],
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

class _Part extends StatelessWidget {
  const _Part({required this.title, required this.note, this.children = const []});
  final String title;
  final String note;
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
        Text(note, style: _small),
        if (children.isNotEmpty) const SizedBox(height: EduSpace.md),
        ...children,
      ],
    ),
  );
}

class _First extends StatelessWidget {
  const _First({required this.code, required this.note});
  final sis.PortalCode code;
  final String note;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _Part(
      title: l.guardianPortalFirst,
      note: note,
      children: [
        _Row(l.guardianPortalAddress, code.page),
        _Row(l.guardianPortalUsername, code.username),
        _Row(l.guardianPortalCode, code.code, large: true),
        const SizedBox(height: EduSpace.md),
        OutlinedButton(
          key: const Key('portal-copy'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(
              ClipboardData(
                text:
                    '${code.page}\n${l.guardianPortalUsername}: ${code.username}\n${l.guardianPortalCode}: ${code.code}',
              ),
            );
            messenger.showSnackBar(SnackBar(content: Text(l.guardianPortalCopied)));
          },
          child: Text(l.guardianPortalCopy),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.large = false});
  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Divider(height: 1, color: EduColors.divider),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label, style: _small),
            const SizedBox(width: EduSpace.lg),
            Expanded(
              child: SelectableText(
                value,
                textDirection: TextDirection.ltr,
                textAlign: Directionality.of(context) == TextDirection.rtl ? TextAlign.left : TextAlign.right,
                style: large
                    ? const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold, letterSpacing: 2)
                    : const TextStyle(fontWeight: EduFont.semibold),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
