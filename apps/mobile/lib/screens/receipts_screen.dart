import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/documents.dart';
import '../widgets/money.dart';
import 'invoices_screen.dart';

void openReceipts(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ReceiptsScreen()));

/// دفعات ولي الأمر من أي طريق: من التطبيق أو عند خزينة المدرسة. الضغط يفتح ملف الإيصال.
class ReceiptsScreen extends StatelessWidget {
  const ReceiptsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianReceiptsTitle), backgroundColor: EduColors.surface),
      body: SafeArea(
        child: LoadView<List<sis.MyPayment>>(
          load: () => session.authed((_, s) async => (await sis.GuardianApi(s).listMyPayments())?.items ?? const []),
          builder: (context, items) => ListView(
            padding: const EdgeInsets.all(EduSpace.lg),
            children: [
              if (items.isEmpty) Text(l.guardianReceiptsEmpty, style: const TextStyle(color: EduColors.textMuted)),
              for (final p in items) ...[_Receipt(p), const SizedBox(height: EduSpace.sm)],
            ],
          ),
        ),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt(this.payment);
  final sis.MyPayment payment;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final p = payment;
    const small = TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted);
    return Semantics(
      button: true,
      hint: l.guardianReceiptsOpen(ltr(p.receiptNumber)),
      child: EduCard(
        onTap: () => openDocument(context, (s) async => (await sis.GuardianApi(s).createMyReceiptLink(p.id))?.path),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ltr(p.receiptNumber), style: const TextStyle(fontWeight: EduFont.semibold)),
                  Text(
                    '${longDate(p.receivedAt.toLocal(), locale, weekday: false)} · ${methodText(l, p.method)}',
                    style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textNav),
                  ),
                  if (p.invoices.isNotEmpty)
                    Text(l.guardianReceiptsFor(p.invoices.map((i) => ltr(i.invoiceNumber)).join(' · ')), style: small),
                  if (p.credit > 0) Text(l.guardianReceiptsCredit(money(p.credit)), style: small),
                  for (final r in p.refunds.where((r) => r.status != 'failed'))
                    Text(
                      r.status == 'pending'
                          ? l.guardianReceiptsRefunding(money(r.amount))
                          : l.guardianReceiptsRefunded(
                              money(r.amount),
                              longDate(r.at.toLocal(), locale, weekday: false),
                              ltr(r.number),
                            ),
                      style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textNav),
                    ),
                ],
              ),
            ),
            const SizedBox(width: EduSpace.md),
            Text(l.guardianFeesSar(money(p.amount)), style: const TextStyle(fontWeight: EduFont.bold)),
            const SizedBox(width: EduSpace.sm),
            const Icon(Icons.picture_as_pdf_outlined, size: 18, color: EduColors.textMuted),
          ],
        ),
      ),
    );
  }
}
