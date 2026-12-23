import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/money.dart';
import '../widgets/qr_view.dart';

/// فواتير ولي الأمر، أو null لمدرسة بلا وحدة الرسوم (403).
Future<sis.MyInvoices?> loadMyInvoices(sis.ApiClient api) async {
  try {
    return await sis.GuardianApi(api).listMyInvoices();
  } on sis.ApiException catch (e) {
    if (e.code == 403) return null;
    rethrow;
  }
}

String invoiceTitle(AppLocalizations l, int seq, bool opening) =>
    opening ? l.guardianFeesOpening : l.guardianFeesInstallment(ltr('$seq'));

bool isOverdue(DateTime due) => DateUtils.dateOnly(DateTime.now()).isAfter(DateUtils.dateOnly(due));

String dueText(AppLocalizations l, DateTime due, Locale locale) =>
    isOverdue(due) ? l.guardianFeesOverdue(longDate(due, locale)) : l.guardianFeesDueOn(longDate(due, locale));

void openInvoice(BuildContext context, String id) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => InvoiceScreen(id: id)));

/// كل فواتير ولي الأمر في مدرسته، الأحدث أولًا.
class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final session = AppScope.of(context).session;
    return LoadView<List<sis.MyInvoice>>(
      load: () => session.authed((_, s) async => (await loadMyInvoices(s))?.items ?? const []),
      builder: (context, items) => ListView(
        padding: const EdgeInsets.fromLTRB(EduSpace.lg, EduSpace.xxl, EduSpace.lg, EduSpace.lg),
        children: [
          Semantics(
            header: true,
            child: Text(
              l.guardianNavInvoices,
              style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
            ),
          ),
          const SizedBox(height: EduSpace.lg),
          if (items.isEmpty) Text(l.guardianFeesEmpty, style: const TextStyle(color: EduColors.textMuted)),
          for (final i in items) ...[
            EduCard(
              onTap: () => openInvoice(context, i.id),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoiceTitle(l, i.installmentSeq, i.isOpeningBalance),
                          style: const TextStyle(fontWeight: EduFont.semibold),
                        ),
                        Text(
                          i.students.map((s) => localizedSisText(s, locale)).join(' · '),
                          style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textNav),
                        ),
                        Text(
                          i.outstanding > 0 ? dueText(l, i.dueOn, locale) : ltr(i.number),
                          style: TextStyle(
                            fontSize: EduFont.xs,
                            color: i.outstanding > 0 && isOverdue(i.dueOn) ? EduColors.danger : EduColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: EduSpace.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(l.guardianFeesSar(money(i.total)), style: const TextStyle(fontWeight: EduFont.bold)),
                      Text(
                        i.outstanding > 0 ? l.guardianFeesRemaining(money(i.outstanding)) : l.guardianFeesSettled,
                        style: TextStyle(
                          fontSize: EduFont.xs,
                          color: i.outstanding > 0 ? EduColors.warning : EduColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: EduSpace.sm),
          ],
        ],
      ),
    );
  }
}

/// الفاتورة: حصة كل ابن بعد خصمه، والضريبة، والمتبقي واستحقاقه بالتاريخين، ورمز QR وملف PDF.
class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    return LoadView<sis.MyInvoiceDetail>(
      load: () => session.authed((_, s) async => (await sis.GuardianApi(s).getMyInvoice(id))!),
      builder: (context, data) => _Invoice(data),
    ).asPage();
  }
}

extension on Widget {
  /// صفحة بزر رجوع؛ العنوان داخل المحتوى لأنه يُعرف بعد التحميل.
  Widget asPage() => Scaffold(
    appBar: AppBar(backgroundColor: EduColors.surface, toolbarHeight: 48),
    body: SafeArea(child: this),
  );
}

class _Invoice extends StatefulWidget {
  const _Invoice(this.data);
  final sis.MyInvoiceDetail data;

  @override
  State<_Invoice> createState() => _InvoiceState();
}

class _InvoiceState extends State<_Invoice> {
  bool _busy = false;
  String? _error;

  /// الرابط مؤقت (5 دقائق) ويفتحه المتصفح أو قارئ PDF في الجهاز بلا رمز الدخول.
  Future<void> _openPdf() async {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final link = await scope.session.authed((_, s) => sis.GuardianApi(s).createMyInvoiceLink(widget.data.invoice.id));
      final opened = await launchUrl(
        Uri.parse('${scope.settings.server}/api/sis/${link!.path}'),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) error = l.guardianFeesPdfFailed;
    } on AppError catch (e) {
      error = errorText(l, e);
    } catch (_) {
      error = l.guardianFeesPdfFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final i = widget.data.invoice;
    final hijri = localizedSisText(widget.data.dueOnHijri, locale);
    final due = longDate(i.dueOn, locale);
    const small = TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted);
    return ListView(
      padding: const EdgeInsets.all(EduSpace.lg),
      children: [
        Semantics(
          header: true,
          child: Text(
            invoiceTitle(l, i.installmentSeq, i.isOpeningBalance),
            style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
          ),
        ),
        Text(
          l.guardianFeesNumberIssued(ltr(i.number), longDate(i.issuedAt.toLocal(), locale, weekday: false)),
          style: small,
        ),
        const SizedBox(height: EduSpace.lg),
        EduCard(
          padding: const EdgeInsets.all(EduSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final s in i.students) _student(context, i, s),
              const Divider(color: EduColors.divider),
              if (!i.isOpeningBalance) _row(i.tax == 0 ? l.guardianFeesVatCitizen : l.guardianFeesVat, money(i.tax)),
              _row(l.guardianFeesTotal, money(i.total), weight: EduFont.semibold),
              for (final n in i.creditNotes)
                _row(l.guardianFeesCredited(ltr(n.number)), money(-n.total), color: EduColors.success),
              if (i.paid > 0) _row(l.guardianFeesPaid, money(-i.paid), color: EduColors.success),
              const Divider(color: EduColors.divider),
              _row(l.guardianFeesLeft, l.guardianFeesSar(money(i.outstanding)), weight: EduFont.bold, size: EduFont.h3),
              if (i.outstanding > 0)
                Text(
                  isOverdue(i.dueOn) ? '${l.guardianFeesOverdue(due)} · $hijri' : l.guardianFeesDueOnBoth(due, hijri),
                  style: TextStyle(
                    fontSize: EduFont.xs,
                    color: isOverdue(i.dueOn) ? EduColors.danger : EduColors.warning,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: EduSpace.lg),
        EduCard(
          child: Row(
            children: [
              if (widget.data.qr != null) ...[
                QrView(widget.data.qr!, size: 132, label: l.guardianFeesQr),
                const SizedBox(width: EduSpace.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.data.qr == null ? l.guardianFeesOpeningNote : l.guardianFeesQrNote, style: small),
                    const SizedBox(height: EduSpace.sm),
                    OutlinedButton(
                      key: const Key('open-pdf'),
                      onPressed: _busy ? null : _openPdf,
                      child: Text(l.guardianFeesPdf),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[const SizedBox(height: EduSpace.md), ErrorBanner(_error!)],
      ],
    );
  }

  /// حصة الابن بعد الخصم وقبل الضريبة، وتحتها بنوده وما خُصم منها.
  Widget _student(BuildContext context, sis.InvoiceDetail invoice, sis.InvoiceStudent student) {
    final locale = Localizations.localeOf(context);
    final lines = invoice.lines.where((l) => l.studentId == student.studentId).toList();
    final net = lines.fold(0.0, (sum, l) => sum + l.amount - l.discount);
    final grade = student.grade == null ? '' : ' · ${localizedSisText(student.grade!, locale)}';
    const small = TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _row('${localizedSisText(student.name, locale)}$grade', money(net)),
          if (lines.length > 1)
            Text(lines.map((l) => '${localizedSisText(l.item, locale)} ${money(l.amount)}').join(' · '), style: small),
          for (final l in lines.where((l) => l.discount > 0))
            Text(
              '${l.discounts.map((d) => localizedSisText(d, locale)).join(' + ')}: ${money(-l.discount)}',
              style: small,
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {FontWeight? weight, double size = EduFont.body, Color? color}) {
    final style = TextStyle(fontSize: size, fontWeight: weight, color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: EduSpace.md),
          Text(value, style: style),
        ],
      ),
    );
  }
}
