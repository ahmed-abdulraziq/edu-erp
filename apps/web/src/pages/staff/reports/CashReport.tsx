import { Badge, Button, TextInput, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { printVoucher, useMethodText } from '../methods';
import { money, timeOf } from '../money';
import { Card, CardTitle, isolate, Ltr } from '../ui';
import { ExcelButton, Figure, Figures, ReportTable } from './parts';

export function CashReport() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const methodText = useMethodText();
  const [date, setDate] = useState(schoolToday());
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/reports/cash', { params: { query: { date } } })), [date]);
  return (
    <>
      <div className="reports-head">
        <TextInput type="date" dir="ltr" label={t('attend.date')} value={date} max={schoolToday()} onChange={(e) => e.currentTarget.value && setDate(e.currentTarget.value)} />
        <ExcelButton name={`${t('reports.cash')}-${date}`} load={() => unwrap(staffApi.sis.GET('/reports/cash/excel', { params: { query: { date, locale } }, parseAs: 'blob' }))} />
      </div>
      <LoadState loaded={loaded}>
        {(r) => (
          <>
            <Figures>
              <Figure testId="report-cash" label={t('reports.cash.total')} value={money(r.total)} note={t('reports.cash.receipts', { count: String(r.receipts) })} />
              {r.refunds.length > 0 && <Figure testId="report-cash-refunded" label={t('reports.cash.refunded')} value={money(r.refunded)} note={t('reports.cash.vouchers', { count: String(r.refunds.length) })} />}
              {r.methods.slice(0, 3).map((m) => (
                <Figure key={m.method} label={t(`method.${m.method}`)} value={money(m.amount)} note={t('reports.cash.receipts', { count: String(m.receipts) })} />
              ))}
            </Figures>
            {r.online_total > 0 && (
              <Text fz="sm" c="dimmed">
                {t('reports.cash.online')}: {t('money.sar', { amount: money(r.online_total) })}
              </Text>
            )}
            {r.tills.length > 0 && (
              <Card>
                <CardTitle>{t('reports.cash.tills')}</CardTitle>
                <ReportTable
                  rows={r.tills}
                  keyOf={(x) => `${x.number}-${x.opened_at}`}
                  empty=""
                  columns={[
                    {
                      title: t('reports.cash.tills'),
                      cell: (x) => (
                        <>
                          {t('reports.cash.till', { n: String(x.number), name: localized(x.cashier, locale) })}{' '}
                          <Badge variant="light" radius="sm" color={x.closed_at ? 'gray' : 'teal'}>
                            {x.closed_at ? t('reports.cash.closed', { time: isolate(timeOf(x.closed_at)) }) : t('reports.cash.open')}
                          </Badge>
                          {x.close_note && (
                            <Text fz="xs" c="dimmed">
                              {x.close_note}
                            </Text>
                          )}
                        </>
                      ),
                    },
                    { title: t('reports.cash.collected'), number: true, cell: (x) => money(x.day_amount) },
                    { title: t('reports.cash.cash'), number: true, cell: (x) => money(x.day_cash) },
                    { title: t('reports.cash.refundedCash'), number: true, cell: (x) => (x.day_refunded > 0 ? money(-x.day_refunded) : '—') },
                    { title: t('reports.cash.expected'), number: true, cell: (x) => (x.expected_cash === null ? '—' : money(x.expected_cash)) },
                    { title: t('reports.cash.counted'), number: true, cell: (x) => (x.counted_cash === null ? '—' : money(x.counted_cash)) },
                    { title: t('reports.cash.difference'), number: true, cell: (x) => (x.difference === null ? '—' : money(x.difference)) },
                  ]}
                />
              </Card>
            )}
            <Card>
              <CardTitle>{t('reports.cash.list')}</CardTitle>
              <ReportTable
                rows={r.payments}
                keyOf={(p) => p.id}
                empty={t('reports.cash.none')}
                columns={[
                  { title: t('payments.receipt'), cell: (p) => <Ltr>{p.receipt_number}</Ltr> },
                  { title: t('payments.time'), cell: (p) => isolate(timeOf(p.received_at)) },
                  { title: t('invoices.guardian'), cell: (p) => localized(p.guardian, locale) },
                  { title: t('collect.method'), cell: (p) => methodText({ method: p.method, till: p.till }) },
                  { title: t('collect.amount'), number: true, cell: (p) => <b>{money(p.amount)}</b>, total: money(r.total) },
                ]}
              />
            </Card>
            {r.refunds.length > 0 && (
              <Card>
                <CardTitle>{t('reports.cash.refunds')}</CardTitle>
                <ReportTable
                  rows={r.refunds}
                  keyOf={(x) => x.id}
                  empty=""
                  columns={[
                    { title: t('refund.voucher'), cell: (x) => <Button variant="subtle" size="compact-sm" aria-label={t('refund.printLabel', { number: isolate(x.number) })} onClick={() => printVoucher(x)}><Ltr>{x.number}</Ltr></Button> },
                    { title: t('payments.time'), cell: (x) => isolate(timeOf(x.refunded_at)) },
                    { title: t('invoices.guardian'), cell: (x) => localized(x.guardian, locale) },
                    { title: t('reports.cash.fromReceipt'), cell: (x) => <Ltr>{x.receipt_number}</Ltr> },
                    { title: t('collect.method'), cell: (x) => t(`refund.way.${x.way}`) },
                    { title: t('collect.amount'), number: true, cell: (x) => <b>{money(x.amount)}</b>, total: money(r.refunded) },
                  ]}
                />
              </Card>
            )}
          </>
        )}
      </LoadState>
    </>
  );
}
