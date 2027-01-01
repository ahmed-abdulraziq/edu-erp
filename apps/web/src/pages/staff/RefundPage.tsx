import { Anchor, Button, Group, Radio, Stack, Table, Text, TextInput, Textarea } from '@mantine/core';
import { useMemo, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams, useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { printVoucher, useMethodText } from './methods';
import { money, parseMoney, round2 } from './money';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from './ui';

type Refundable = SisModel<'Refundable'>;
type Refund = SisModel<'RefundItem'>;

/** المبلغ في الحقل كما يُكتب، بلا علامات اتجاه: money للعرض وحده. */
const typed = (value: number) => value.toFixed(2).replace(/\.00$/, '');

/** رد مبلغ من رصيد ولي الأمر: من سنده، وبالطريقة التي تصلح له، وبسند صرف. */
export function RefundPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { guardianId = '' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/accounts/{guardianId}/refundable', { params: { path: { guardianId } } })), [guardianId]);
  const [done, setDone] = useState<Refund>();
  return (
    <LoadState loaded={loaded}>
      {(r) => (
        <>
          <div>
            <Anchor component={Link} to={`/collect?guardian=${guardianId}`} fz="sm">
              {t('refund.back')}
            </Anchor>
            <PageHeader title={t('refund.title', { name: localized(r.guardian, locale) })} subtitle={t('refund.subtitle', { credit: money(r.credit) })} />
          </div>
          {done && <Done refund={done} />}
          {r.payments.length > 0 ? <RefundForm key={`${done?.id}-${r.credit}`} from={r} onDone={(x) => (setDone(x), loaded.reload())} /> : !done && <Text c="dimmed">{t('refund.none')}</Text>}
        </>
      )}
    </LoadState>
  );
}

function Done({ refund }: { refund: Refund }) {
  const { t } = useTranslation();
  const [error, setError] = useState<unknown>();
  const number = isolate(refund.number);
  return (
    <Card p="lg" role="status" style={refund.status === 'succeeded' ? { borderColor: '#A9D6C4', background: '#F2FAF6' } : undefined}>
      <Text fw={600} c={refund.status === 'failed' ? 'red' : undefined} data-testid="refund-result">
        {refund.status === 'succeeded'
          ? t('refund.done', { number, amount: money(refund.amount) })
          : refund.status === 'pending'
            ? t('refund.waiting', { number })
            : t('refund.failed', { error: isolate(refund.error ?? '') })}
      </Text>
      {refund.status === 'succeeded' && (
        <Button mt="sm" variant="default" onClick={() => printVoucher(refund).catch(setError)}>
          {t('refund.voucher')}
        </Button>
      )}
      <ErrorAlert error={error} />
    </Card>
  );
}

function RefundForm({ from, onDone }: { from: Refundable; onDone: (r: Refund) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [params] = useSearchParams();
  const methodText = useMethodText();
  const first = from.payments.find((p) => p.payment_id === params.get('payment')) ?? from.payments[0]!;
  const [chosen, setChosen] = useState(first);
  const [way, setWay] = useState(first.ways[0]!);
  const [text, setText] = useState(typed(first.available));
  const [reason, setReason] = useState('');
  const [reference, setReference] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const amount = parseMoney(text);
  // المعرّف ثابت ما دام الطلب هو نفسه: إعادة الضغط بعد انقطاع لا ترد المبلغ مرتين
  const requestId = useMemo(() => crypto.randomUUID(), [chosen.payment_id, way, amount]); // eslint-disable-line react-hooks/exhaustive-deps

  const pick = (id: string) => {
    const next = from.payments.find((p) => p.payment_id === id)!;
    setChosen(next);
    setText(typed(next.available));
    if (!next.ways.includes(way)) setWay(next.ways[0]!);
  };
  const hint = (w: string) =>
    w === 'gateway' ? `${t('refund.way.gateway.hint')} ${t('refund.way.gateway.once')}`
      : w === 'cash' ? (from.till_cash === null ? t('refund.way.cash.closed') : t('refund.way.cash.hint', { amount: money(from.till_cash) }))
        : t('refund.way.bank_transfer.hint');
  const ready = !!amount && amount <= chosen.available && !!reason.trim() && (way !== 'bank_transfer' || !!reference.trim()) && (way !== 'cash' || (from.till_cash !== null && amount <= from.till_cash));
  const refund = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const body = { request_id: requestId, amount, way, reason: reason.trim(), reference: way === 'bank_transfer' ? reference.trim() : null };
      onDone(await unwrap(staffApi.sis.POST('/fees/payments/{paymentId}/refunds', { params: { path: { paymentId: chosen.payment_id } }, body })));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  const row = (label: string, value: string) => (
    <Group justify="space-between" wrap="nowrap">
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fw={600}>{value}</Text>
    </Group>
  );
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 16, alignItems: 'flex-start' }}>
      <Stack gap="md" style={{ flex: '2 1 520px', minWidth: 0 }}>
        <Card>
          <CardTitle>{t('refund.from')}</CardTitle>
          <Text px="lg" pt="md" fz="sm" c="dimmed">
            {t('refund.fromHint')}
          </Text>
          <Radio.Group value={chosen.payment_id} onChange={pick} aria-label={t('refund.from')}>
            <Table.ScrollContainer minWidth={480}>
              <Table verticalSpacing="sm" horizontalSpacing="lg">
                <Table.Thead>
                  <Table.Tr>
                    <Table.Th w={44} />
                    <Table.Th>{t('refund.receipt')}</Table.Th>
                    <Table.Th ta="end">{t('refund.value')}</Table.Th>
                    <Table.Th ta="end">{t('refund.available')}</Table.Th>
                  </Table.Tr>
                </Table.Thead>
                <Table.Tbody>
                  {from.payments.map((p) => (
                    <Table.Tr key={p.payment_id} style={p === chosen ? { background: tokens.color.surfaceMuted } : undefined} onClick={() => p !== chosen && pick(p.payment_id)}>
                      <Table.Td>
                        <Radio value={p.payment_id} aria-label={p.receipt_number} />
                      </Table.Td>
                      <Table.Td>
                        <Text fw={600}>
                          <Ltr>{p.receipt_number}</Ltr>
                        </Text>
                        <Text fz="xs" c="dimmed">
                          {methodText(p)} · {formatDate(p.received_at, locale)}
                        </Text>
                      </Table.Td>
                      <Table.Td ta="end">{money(p.amount)}</Table.Td>
                      <Table.Td ta="end" fw={700}>
                        {money(p.available)}
                      </Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </Table.ScrollContainer>
          </Radio.Group>
        </Card>
        <Card>
          <CardTitle>{t('refund.way')}</CardTitle>
          <Radio.Group value={way} onChange={setWay} aria-label={t('refund.way')} p="lg">
            <Stack>
              {chosen.ways.map((w) => (
                <Radio key={w} value={w} label={t(`refund.way.${w}`)} description={hint(w)} disabled={w === 'cash' && from.till_cash === null} />
              ))}
            </Stack>
          </Radio.Group>
        </Card>
      </Stack>
      <Card p="lg" style={{ flex: '1 1 300px', minWidth: 0 }}>
        <Stack>
          <TextInput label={t('refund.amount')} inputMode="decimal" dir="ltr" value={text} error={text !== '' && (!amount || amount > chosen.available)} onChange={(e) => setText(e.currentTarget.value)} />
          {way === 'bank_transfer' && <TextInput label={t('refund.reference')} dir="ltr" maxLength={100} value={reference} onChange={(e) => setReference(e.currentTarget.value)} />}
          <Textarea label={t('refund.reason')} maxLength={300} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
          <div>
            {row(t('refund.remains'), money(round2(from.credit - (amount ?? 0))))}
            {row(t('refund.to'), t(`refund.way.${way}`))}
          </div>
          <ErrorAlert error={error} />
          <Button size="md" loading={busy} disabled={!ready} onClick={refund}>
            {t('refund.do', { amount: money(amount ?? 0) })}
          </Button>
          <Text fz="xs" c="dimmed" lh={1.7}>
            {t('refund.final')}
          </Text>
        </Stack>
      </Card>
    </div>
  );
}
