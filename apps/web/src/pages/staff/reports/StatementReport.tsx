import { Button, Group, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../money';
import { PayerSearch } from '../PayerSearch';
import { Card, formatDate, Ltr } from '../ui';
import { ExcelButton, Figure, Figures, Filters, ReportTable } from './parts';

type Entry = SisModel<'StatementEntry'>;

export function StatementReport() {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const guardian = params.get('guardian');
  if (guardian) return <Statement key={guardian} guardianId={guardian} onChange={() => setParams({})} />;
  return (
    <Card p="lg">
      <Text mb="md">{t('reports.statement.pick')}</Text>
      <PayerSearch onPick={(id) => setParams({ guardian: id })} />
    </Card>
  );
}

function Statement({ guardianId, onChange }: { guardianId: string; onChange: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [period, setPeriod] = useState<{ from?: string; to?: string }>({}); // فارغ: من أول حركة إلى اليوم
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/reports/statement/{guardianId}', { params: { path: { guardianId }, query: period } })), [guardianId, period]);
  const which = (e: Entry) => (e.is_opening_balance ? t('invoices.openingOne') : e.is_final ? t('invoices.final') : t('invoices.installment', { n: String(e.installment_seq) }));
  const what = (e: Entry) =>
    e.kind === 'invoice' ? which(e)
    : e.kind === 'credit_note' ? t('reports.statement.creditNote', { which: which(e) })
    : e.kind === 'payment' ? t('reports.statement.payment', { method: t(`method.${e.method}`) })
    : t('reports.statement.refund');
  const side = (balance: number) => t(balance > 0 ? 'reports.statement.owes' : balance < 0 ? 'reports.statement.inFavor' : 'reports.statement.even');

  return (
    <LoadState loaded={loaded}>
      {(r) => {
        const pick = (key: 'from' | 'to') => (value: string) => {
          if (!value) return;
          const next = { from: r.from, to: r.to, [key]: value };
          setPeriod(next.from > next.to ? { from: value, to: value } : next);
        };
        return (
          <>
            <Card p="lg">
              <Group justify="space-between">
                <div>
                  <Text fz={tokens.font.size.h3} fw={700}>
                    {localized(r.guardian, locale)}
                  </Text>
                  <Text fz="sm" c="dimmed">
                    {t('collect.payerOf', { names: r.students.map((s) => localized(s, locale)).join(' · ') })}
                  </Text>
                </div>
                <Button variant="subtle" onClick={onChange}>
                  {t('reports.statement.change')}
                </Button>
              </Group>
            </Card>
            <div className="reports-head">
              <Filters>
                <TextInput type="date" dir="ltr" label={t('reports.attendance.from')} value={r.from} onChange={(e) => pick('from')(e.currentTarget.value)} />
                <TextInput type="date" dir="ltr" label={t('reports.attendance.to')} value={r.to} onChange={(e) => pick('to')(e.currentTarget.value)} />
              </Filters>
              <ExcelButton name={`${t('reports.statement')}-${r.to}`}
                load={() => unwrap(staffApi.sis.GET('/reports/statement/{guardianId}/excel', { params: { path: { guardianId }, query: { ...period, locale } }, parseAs: 'blob' }))} />
            </div>
            <Figures>
              <Figure label={t('reports.statement.openingBalance')} value={money(Math.abs(r.opening_balance))} note={side(r.opening_balance)} />
              <Figure label={t('reports.statement.charged')} value={money(r.charged)} note={t('reports.collection.sar')} />
              <Figure label={t('reports.statement.paid')} value={money(r.paid)} note={t('reports.collection.sar')} />
              <Figure testId="report-balance" label={t('reports.statement.closing')} value={money(Math.abs(r.closing_balance))} note={side(r.closing_balance)} />
            </Figures>
            <Card>
              <ReportTable<Entry>
                rows={r.entries}
                keyOf={(e, i) => `${e.number}-${i}`}
                empty={t('reports.statement.empty')}
                columns={[
                  { title: t('reports.statement.date'), cell: (e) => formatDate(e.date, locale) },
                  { title: t('reports.statement.details'), cell: what },
                  { title: t('reports.statement.number'), cell: (e) => <Ltr>{e.number}</Ltr> },
                  { title: t('reports.statement.charge'), number: true, cell: (e) => (e.charge ? money(e.charge) : '') },
                  { title: t('reports.statement.credit'), number: true, cell: (e) => (e.paid ? money(e.paid) : '') },
                  { title: t('reports.statement.balance'), number: true, cell: (e) => <b>{money(e.balance)}</b> },
                ]}
              />
            </Card>
          </>
        );
      }}
    </LoadState>
  );
}
