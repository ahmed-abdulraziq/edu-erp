import { Button, Group, Modal, Pagination, SegmentedControl, Select, SimpleGrid, Stack, Table, Tabs, Text, TextInput, Textarea, Title, UnstyledButton } from '@mantine/core';
import { useDebouncedValue, useDisclosure } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { allocate } from './allocation';
import { datesOf } from './dates';
import { daysFromNow, money, parseMoney, round2, timeOf } from './money';
import { Reconciliation } from './Reconciliation';
import { printReceipt, useMethodText } from './methods';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from './ui';

type Account = SisModel<'GuardianAccount'>;
type Payment = SisModel<'PaymentItem'>;
type Till = SisModel<'Till'>;

const methods = ['cash', 'mada', 'bank_transfer'] as const;
const riyadhToday = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());

export function CollectPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const collects = can(me, 'sis.fees', 'sis.fees.collect');
  const [params, setParams] = useSearchParams();
  const tab = params.get('tab') ?? (collects ? 'pay' : 'payments');
  const till = useLoad(() => (collects ? unwrap(staffApi.sis.GET('/fees/till')) : Promise.resolve({ open: null })), [collects]);
  const open = till.data?.open ?? null;
  const today = datesOf(new Date(), locale).gregorian;
  return (
    <>
      <PageHeader
        title={t('collect.title')}
        subtitle={`${today}${collects && till.data ? ` · ${open ? t('collect.tillOpen', { n: String(open.number), time: isolate(timeOf(open.opened_at)) }) : t('collect.tillClosed')}` : ''}`}
      />
      <Tabs value={tab} onChange={(v) => setParams(v ? { tab: v } : {}, { replace: true })} keepMounted={false}>
        <Tabs.List mb="lg">
          {collects && <Tabs.Tab value="pay">{t('collect.tab.pay')}</Tabs.Tab>}
          <Tabs.Tab value="payments">{t('collect.tab.payments')}</Tabs.Tab>
          <Tabs.Tab value="tills">{t('collect.tab.tills')}</Tabs.Tab>
        </Tabs.List>
        {collects && (
          <Tabs.Panel value="pay">
            <LoadState loaded={till}>{() => <Collect till={open} onTill={till.reload} />}</LoadState>
          </Tabs.Panel>
        )}
        <Tabs.Panel value="payments">
          <Payments />
        </Tabs.Panel>
        <Tabs.Panel value="tills">
          <Stack gap="lg">
            <Reconciliation />
            <TillList />
          </Stack>
        </Tabs.Panel>
      </Tabs>
    </>
  );
}

function Collect({ till, onTill }: { till: Till | null; onTill: () => void }) {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const guardian = params.get('guardian');
  const [receipt, setReceipt] = useState<Payment>();
  const pick = (id: string | null) => {
    setReceipt(undefined);
    setParams(id ? { guardian: id } : {}, { replace: true });
  };
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 16, alignItems: 'flex-start' }}>
      <Stack gap="md" style={{ flex: '2 1 560px', minWidth: 0 }}>
        <Search onPick={pick} />
        {guardian ? (
          <AccountPanel key={guardian} guardianId={guardian} canPay={!!till} onPaid={(p) => (setReceipt(p), onTill())} onCancel={() => pick(null)} />
        ) : (
          <Text c="dimmed">{t('collect.pick')}</Text>
        )}
      </Stack>
      <Stack gap="md" style={{ flex: '1 1 300px', minWidth: 0 }}>
        {receipt && <Receipt payment={receipt} onAgain={() => pick(null)} />}
        {till ? <TillCard till={till} onClosed={onTill} /> : <OpenTill onOpened={onTill} />}
        <Card p="lg">
          <Title order={2} fz={tokens.font.size.body} mb={6}>
            {t('collect.online')}
          </Title>
          <Text fz="sm" c="dimmed" lh={1.7}>
            {t('collect.onlineNote')}
          </Text>
        </Card>
      </Stack>
    </div>
  );
}

function Search({ onPick }: { onPick: (id: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 250);
  const found = useLoad(() => (q.length >= 2 ? unwrap(staffApi.sis.GET('/fees/accounts', { params: { query: { q } } })) : Promise.resolve(null)), [q]);
  return (
    <div>
      <TextInput type="search" label={t('collect.search')} description={t('collect.searchHint')} value={text} onChange={(e) => setText(e.currentTarget.value)} />
      <ErrorAlert error={found.error} />
      {text.trim().length >= 2 && found.data && (
        <Card mt="xs" role="listbox" aria-label={t('collect.search')}>
          {found.data.length === 0 && (
            <Text p="md" c="dimmed">
              {t('collect.noMatch')}
            </Text>
          )}
          {found.data.map((a) => (
            <UnstyledButton key={a.guardian_id} role="option" aria-selected={false} w="100%" px="lg" py="sm" mih={tokens.size.control} style={{ borderBottom: `1px solid ${tokens.color.divider}` }}
              onClick={() => (setText(''), onPick(a.guardian_id))}>
              <Group justify="space-between" wrap="nowrap">
                <div style={{ minWidth: 0 }}>
                  <Text fw={600}>{localized(a.guardian, locale)}</Text>
                  <Text fz="sm" c="dimmed">
                    {a.students.map((s) => localized(s, locale)).join(' · ')}
                  </Text>
                </div>
                <Text fw={600} style={{ whiteSpace: 'nowrap' }}>
                  {t('money.sar', { amount: money(a.outstanding) })}
                </Text>
              </Group>
            </UnstyledButton>
          ))}
        </Card>
      )}
    </div>
  );
}

function AccountPanel({ guardianId, canPay, onPaid, onCancel }: { guardianId: string; canPay: boolean; onPaid: (p: Payment) => void; onCancel: () => void }) {
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/accounts/{guardianId}', { params: { path: { guardianId } } })), [guardianId]);
  const [refunded, setRefunded] = useState<Account>();
  return (
    <LoadState loaded={loaded}>
      {(first) => (
        <AccountView
          account={refunded ?? first}
          canPay={canPay}
          onRefunded={setRefunded}
          onPaid={(p) => (setRefunded(undefined), loaded.reload(), onPaid(p))}
          onCancel={onCancel}
        />
      )}
    </LoadState>
  );
}

function AccountView({ account, canPay, onPaid, onRefunded, onCancel }: { account: Account; canPay: boolean; onPaid: (p: Payment) => void; onRefunded: (a: Account) => void; onCancel: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const methodText = useMethodText();
  return (
    <>
      <Card p="lg">
        <Group justify="space-between" gap="xl" align="flex-start">
          <div style={{ flex: '1 1 220px' }}>
            <Text fz={tokens.font.size.h3} fw={700}>
              {localized(account.guardian, locale)}
            </Text>
            <Text fz="sm" c="dimmed">
              {t('collect.payerOf', { names: account.students.map((s) => localized(s.name, locale)).join(' · ') })}
            </Text>
          </div>
          <div>
            <Text fz="xs" c="dimmed">
              {t('collect.dueNow')}
            </Text>
            <Text fz={22} fw={700} data-testid="due-now">
              {t('money.sar', { amount: money(account.outstanding) })}
            </Text>
            {account.overdue > 0 && (
              <Text fz="xs" c="red">
                {t('collect.overdue', { amount: money(account.overdue) })}
              </Text>
            )}
          </div>
          <div>
            <Text fz="xs" c="dimmed">
              {t('collect.credit')}
            </Text>
            <Text fz={22} fw={700} data-testid="credit">
              {money(account.credit)}
            </Text>
            {account.credit > 0 && can(me, 'sis.fees', 'sis.fees.issue') && <Refund account={account} onDone={onRefunded} />}
          </div>
        </Group>
      </Card>

      <Card>
        <CardTitle>{t('collect.openInvoices')}</CardTitle>
        {account.invoices.length === 0 ? (
          <Text p="lg" c="dimmed">
            {t('collect.noOpen')}
          </Text>
        ) : (
          <Table.ScrollContainer minWidth={620}>
            <Table verticalSpacing="sm" horizontalSpacing="lg">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>{t('collect.invoice')}</Table.Th>
                  <Table.Th>{t('invoices.dueOn')}</Table.Th>
                  <Table.Th ta="end">{t('money.total')}</Table.Th>
                  <Table.Th ta="end">{t('invoice.paid')}</Table.Th>
                  <Table.Th ta="end">{t('pay.left')}</Table.Th>
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {account.invoices.map((i) => {
                  const due = daysFromNow(i.due_on, locale);
                  return (
                    <Table.Tr key={i.id}>
                      <Table.Td>
                        <Text fw={600}>
                          <Ltr>{i.number}</Ltr>
                        </Text>
                        <Text fz="xs" c="dimmed">
                          {i.is_opening_balance ? t('invoices.openingOne') : i.is_final ? t('invoices.final') : t('invoices.installment', { n: String(i.installment_seq) })} · {t('collect.students', { count: String(i.students) })}
                        </Text>
                      </Table.Td>
                      <Table.Td>
                        {formatDate(i.due_on, locale)}
                        <Text fz="xs" c={due.days < 0 ? 'red' : due.days <= 7 ? 'orange.8' : 'dimmed'}>
                          {due.text}
                        </Text>
                      </Table.Td>
                      <Table.Td ta="end">{money(round2(i.total - i.credited))}</Table.Td>
                      <Table.Td ta="end">{money(i.paid)}</Table.Td>
                      <Table.Td ta="end" fw={700}>
                        {money(i.outstanding)}
                      </Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        )}
        {account.next && (
          <Text px="lg" py="sm" fz="sm" c="dimmed" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
            {t('collect.next', { n: String(account.next.seq), percent: String(account.next.percent), date: formatDate(account.next.issues_on, locale) })}
          </Text>
        )}
      </Card>

      <PaymentForm key={account.payments[0]?.id ?? 'none'} account={account} canPay={canPay} onPaid={onPaid} onCancel={onCancel} />

      {account.payments.length > 0 && (
        <Card>
          <CardTitle>{t('collect.previous')}</CardTitle>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Tbody>
              {account.payments.map((p) => (
                <Table.Tr key={p.id}>
                  <Table.Td>
                    <Ltr>{p.receipt_number}</Ltr>
                    <Text fz="xs" c="dimmed">
                      {methodText(p)}
                    </Text>
                  </Table.Td>
                  <Table.Td>{formatDate(p.received_at, locale)}</Table.Td>
                  <Table.Td ta="end" fw={600}>
                    {money(p.amount)}
                  </Table.Td>
                  <Table.Td ta="end">
                    <Button variant="subtle" size="compact-sm" onClick={() => printReceipt(p)}>
                      {t('collect.print')}
                    </Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Card>
      )}
    </>
  );
}

function PaymentForm({ account, canPay, onPaid, onCancel }: { account: Account; canPay: boolean; onPaid: (p: Payment) => void; onCancel: () => void }) {
  const { t } = useTranslation();
  const [text, setText] = useState(account.outstanding > 0 ? account.outstanding.toFixed(2).replace(/\.00$/, '') : '');
  const [invoice, setInvoice] = useState('oldest');
  const [method, setMethod] = useState<(typeof methods)[number]>('cash');
  const [reference, setReference] = useState('');
  // معرّف الطلب ثابت لهذه الدفعة: إعادة الضغط بعد انقطاع لا تسجلها مرتين
  const [requestId] = useState(() => crypto.randomUUID());
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const amount = parseMoney(text);
  const { parts, credit } = allocate(account.invoices, amount ?? 0, invoice === 'oldest' ? null : invoice);
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onPaid(
        await unwrap(
          staffApi.sis.POST('/fees/payments', {
            body: { request_id: requestId, guardian_id: account.guardian_id, amount, method, invoice_id: invoice === 'oldest' ? null : invoice, reference: reference.trim() || null },
          }),
        ),
      );
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card p="lg">
      <Stack>
        <Title order={2} fz={tokens.font.size.h3}>
          {t('collect.payment')}
        </Title>
        <SimpleGrid cols={{ base: 1, xs: 2 }}>
          <TextInput label={t('collect.amount')} inputMode="decimal" dir="ltr" value={text} error={text !== '' && !amount} onChange={(e) => setText(e.currentTarget.value)} />
          <Select
            label={t('collect.allocation')}
            allowDeselect={false}
            value={invoice}
            onChange={(v) => setInvoice(v ?? 'oldest')}
            data={[{ value: 'oldest', label: t('collect.oldest') }, ...account.invoices.map((i) => ({ value: i.id, label: isolate(i.number) }))]}
          />
        </SimpleGrid>
        <fieldset style={{ border: 0, margin: 0, padding: 0 }}>
          <Text component="legend" fz="sm" c="dimmed" mb={6}>
            {t('collect.method')}
          </Text>
          <Group gap="xs">
            {methods.map((m) => (
              <Button key={m} variant={method === m ? 'light' : 'default'} aria-pressed={method === m} miw={120} style={method === m ? { border: `2px solid ${tokens.color.primary}` } : undefined} onClick={() => setMethod(m)}>
                {t(m === 'mada' ? 'method.mada.till' : `method.${m}`)}
              </Button>
            ))}
          </Group>
        </fieldset>
        {method !== 'cash' && (
          <TextInput label={t(method === 'bank_transfer' ? 'collect.reference' : 'collect.referencePos')} dir="ltr" maxLength={100} value={reference} onChange={(e) => setReference(e.currentTarget.value)} />
        )}
        {!!amount && (
          <div style={{ background: tokens.color.surfaceMuted, borderRadius: tokens.radius.sm, padding: '12px 14px' }} data-testid="allocation">
            {parts.map((p) => (
              <Text key={p.number} fz="sm">
                {p.left === 0 ? t('collect.willSettle', { number: isolate(p.number) }) : t('collect.willPart', { amount: money(p.amount), number: isolate(p.number), left: money(p.left) })}
              </Text>
            ))}
            {credit > 0 && <Text fz="sm">{t('collect.willCredit', { amount: money(credit) })}</Text>}
          </div>
        )}
        <ErrorAlert error={error} />
        <Group gap="xs">
          <Button miw={200} loading={busy} disabled={!amount || !canPay || (method === 'bank_transfer' && !reference.trim())} onClick={save}>
            {t('collect.save')}
          </Button>
          <Button variant="default" onClick={onCancel}>
            {t('action.cancel')}
          </Button>
          {!canPay && (
            <Text fz="sm" c="orange.8">
              {t('error.till_not_open')}
            </Text>
          )}
        </Group>
      </Stack>
    </Card>
  );
}

function Receipt({ payment, onAgain }: { payment: Payment; onAgain: () => void }) {
  const { t } = useTranslation();
  return (
    <Card p="lg" role="status" style={{ borderColor: '#A9D6C4', background: '#F2FAF6' }}>
      <Text fz="sm" fw={600} c="teal.9">
        {t('collect.receiptIssued')}
      </Text>
      <Text fz={26} fw={700} data-testid="receipt-number">
        <Ltr>{payment.receipt_number}</Ltr>
      </Text>
      <Text mt={6}>
        {t('money.sar', { amount: money(payment.amount) })} · {t(payment.method === 'mada' ? 'method.mada.till' : `method.${payment.method}`)} · {isolate(timeOf(payment.received_at))}
      </Text>
      <Text fz="sm" c="dimmed">
        {t('collect.receiptSent')}
      </Text>
      <Group gap="xs" mt="md">
        <Button variant="default" onClick={() => printReceipt(payment)}>
          {t('collect.print')}
        </Button>
        <Button variant="default" onClick={onAgain}>
          {t('collect.again')}
        </Button>
      </Group>
    </Card>
  );
}

function OpenTill({ onOpened }: { onOpened: () => void }) {
  const { t } = useTranslation();
  const [text, setText] = useState('0');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const opening = parseMoney(text);
  const open = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.sis.POST('/fees/till', { body: { opening_float: opening } }));
      onOpened();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card p="lg">
      <Stack gap="sm">
        <Title order={2} fz={tokens.font.size.h3}>
          {t('till.open')}
        </Title>
        <Text fz="sm" c="dimmed">
          {t('till.openHint')}
        </Text>
        <TextInput label={t('till.float')} inputMode="decimal" dir="ltr" value={text} onChange={(e) => setText(e.currentTarget.value)} />
        <ErrorAlert error={error} />
        <Button loading={busy} disabled={opening === null} onClick={open}>
          {t('till.open')}
        </Button>
      </Stack>
    </Card>
  );
}

function TillCard({ till, onClosed }: { till: Till; onClosed: () => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [text, setText] = useState('');
  const [note, setNote] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const counted = parseMoney(text);
  const difference = counted === null ? null : round2(counted - till.expected_cash);
  const cash = till.methods.find((m) => m.method === 'cash')!.amount;
  const confirm = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.sis.POST('/fees/till/close', { body: { counted_cash: counted, note: note.trim() || null } }));
      close();
      onClosed();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const row = (label: string, value: string, strong = false) => (
    <Group justify="space-between" wrap="nowrap" style={strong ? { borderTop: `1px solid ${tokens.color.divider}`, paddingTop: 10 } : undefined}>
      <Text fw={strong ? 700 : 400}>{label}</Text>
      <Text fw={strong ? 700 : 600} style={{ whiteSpace: 'nowrap' }}>
        {value}
      </Text>
    </Group>
  );
  return (
    <Card p="lg">
      <Stack gap="sm">
        <Title order={2} fz={tokens.font.size.h3}>
          {t('till.today', { n: String(till.number) })}
        </Title>
        {till.methods.map((m) => (
          <div key={m.method}>{row(t('till.line', { method: t(m.method === 'mada' ? 'method.mada.till' : `method.${m.method}`), count: String(m.receipts) }), t('money.sar', { amount: money(m.amount) }))}</div>
        ))}
        {row(t('money.total'), t('money.sar', { amount: money(till.total) }), true)}
        <Text fz="xs" c="dimmed">
          {till.first_receipt ? t('till.range', { from: isolate(till.first_receipt), to: isolate(till.last_receipt ?? '') }) : t('till.none')}
        </Text>
        <Button variant="default" fullWidth onClick={open}>
          {t('till.close')}
        </Button>
      </Stack>
      <Modal opened={opened} onClose={close} title={t('till.close')}>
        <Stack>
          <div>
            {row(t('till.expected'), t('money.sar', { amount: money(till.expected_cash) }))}
            <Text fz="sm" c="dimmed">
              {t('till.expectedNote', { float: money(till.opening_float), cash: money(cash) })}
            </Text>
          </div>
          <TextInput label={t('till.counted')} inputMode="decimal" dir="ltr" data-autofocus value={text} onChange={(e) => setText(e.currentTarget.value)} />
          {difference !== null && (
            <Text fw={600} c={difference === 0 ? 'teal.9' : 'red'} role="status">
              {difference === 0 ? t('till.match') : t(difference > 0 ? 'till.over' : 'till.short', { amount: money(Math.abs(difference)) })}
            </Text>
          )}
          {!!difference && <Textarea label={t('till.note')} maxLength={500} value={note} onChange={(e) => setNote(e.currentTarget.value)} />}
          <ErrorAlert error={error} />
          <Button loading={busy} disabled={difference === null || (difference !== 0 && !note.trim())} onClick={confirm}>
            {t('till.confirmClose')}
          </Button>
        </Stack>
      </Modal>
    </Card>
  );
}

function Refund({ account, onDone }: { account: Account; onDone: (a: Account) => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [text, setText] = useState(String(account.credit));
  const [date, setDate] = useState(riyadhToday);
  const [note, setNote] = useState('');
  const [requestId] = useState(() => crypto.randomUUID());
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const amount = parseMoney(text);
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(
        await unwrap(
          staffApi.sis.POST('/fees/accounts/{guardianId}/refunds', { params: { path: { guardianId: account.guardian_id } }, body: { request_id: requestId, amount, refunded_on: date, note: note.trim() } }),
        ),
      );
      close();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <>
      <Button variant="subtle" size="compact-sm" onClick={open}>
        {t('refund.action')}
      </Button>
      <Modal opened={opened} onClose={close} title={t('refund.action')}>
        <Stack>
          <Text c="dimmed">{t('refund.hint')}</Text>
          <TextInput label={t('collect.amount')} inputMode="decimal" dir="ltr" value={text} onChange={(e) => setText(e.currentTarget.value)} />
          <TextInput type="date" dir="ltr" label={t('refund.date')} max={riyadhToday()} value={date} onChange={(e) => setDate(e.currentTarget.value)} />
          <Textarea label={t('refund.note')} maxLength={500} value={note} onChange={(e) => setNote(e.currentTarget.value)} />
          <ErrorAlert error={error} />
          <Button loading={busy} disabled={!amount || amount > account.credit || !date || !note.trim()} onClick={save}>
            {t('refund.action')}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}

const pageSize = 50;

function Payments() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const methodText = useMethodText();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 250);
  const [source, setSource] = useState('all');
  const [page, setPage] = useState(1);
  useEffect(() => setPage(1), [q, source]);
  const loaded = useLoad(
    () => unwrap(staffApi.sis.GET('/fees/payments', { params: { query: { q: q || undefined, source: source === 'all' ? undefined : source, page, page_size: pageSize } } })),
    [q, source, page],
  );
  return (
    <Stack>
      <Group align="flex-end">
        <TextInput type="search" label={t('payments.search')} value={text} onChange={(e) => setText(e.currentTarget.value)} style={{ flex: '1 1 280px' }} maw={420} />
        <SegmentedControl value={source} onChange={setSource} data={[{ value: 'all', label: t('payments.all') }, { value: 'till', label: t('payments.till') }, { value: 'online', label: t('payments.online') }]} />
      </Group>
      <LoadState loaded={loaded}>
        {(data) => (
          <>
            <Text c="dimmed">{t('payments.totals', { count: String(data.total), amount: money(data.total_amount) })}</Text>
            <Card>
              {data.items.length === 0 ? (
                <Text p="lg" c="dimmed">
                  {t('payments.empty')}
                </Text>
              ) : (
                <Table.ScrollContainer minWidth={760}>
                  <Table verticalSpacing="sm" horizontalSpacing="lg">
                    <Table.Thead>
                      <Table.Tr>
                        <Table.Th>{t('payments.receipt')}</Table.Th>
                        <Table.Th>{t('invoices.guardian')}</Table.Th>
                        <Table.Th>{t('collect.method')}</Table.Th>
                        <Table.Th ta="end">{t('collect.amount')}</Table.Th>
                        <Table.Th>{t('payments.time')}</Table.Th>
                        <Table.Th />
                      </Table.Tr>
                    </Table.Thead>
                    <Table.Tbody>
                      {data.items.map((p) => (
                        <Table.Tr key={p.id}>
                          <Table.Td fw={600}>
                            <Ltr>{p.receipt_number}</Ltr>
                          </Table.Td>
                          <Table.Td>
                            {localized(p.guardian, locale)}
                            <Text fz="xs" c="dimmed">
                              {p.allocations.length > 0 ? t('payments.appliedTo', { numbers: p.allocations.map((a) => isolate(a.invoice_number)).join(t('list.separator')) }) : t('collect.credit')}
                            </Text>
                          </Table.Td>
                          <Table.Td>
                            {methodText(p)}
                            {p.reference && (
                              <Text fz="xs" c="dimmed">
                                <Ltr>{p.reference}</Ltr>
                              </Text>
                            )}
                          </Table.Td>
                          <Table.Td ta="end" fw={600}>
                            {money(p.amount)}
                          </Table.Td>
                          <Table.Td>
                            {formatDate(p.received_at, locale)} {isolate(timeOf(p.received_at))}
                          </Table.Td>
                          <Table.Td ta="end">
                            <Button variant="subtle" size="compact-sm" onClick={() => printReceipt(p)}>
                              {t('collect.print')}
                            </Button>
                          </Table.Td>
                        </Table.Tr>
                      ))}
                    </Table.Tbody>
                  </Table>
                </Table.ScrollContainer>
              )}
            </Card>
            {data.total > pageSize && <Pagination total={Math.ceil(data.total / pageSize)} value={page} onChange={setPage} />}
          </>
        )}
      </LoadState>
    </Stack>
  );
}

function TillList() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/tills')), []);
  return (
    <LoadState loaded={loaded}>
      {(tills) => (
        <Card>
          <CardTitle>{t('till.list')}</CardTitle>
          {tills.length === 0 ? (
            <Text p="lg" c="dimmed">
              {t('till.empty')}
            </Text>
          ) : (
            <Table.ScrollContainer minWidth={820}>
              <Table verticalSpacing="sm" horizontalSpacing="lg">
                <Table.Thead>
                  <Table.Tr>
                    <Table.Th>{t('till.number')}</Table.Th>
                    <Table.Th>{t('till.opened')}</Table.Th>
                    <Table.Th>{t('till.receipts')}</Table.Th>
                    <Table.Th ta="end">{t('money.total')}</Table.Th>
                    <Table.Th ta="end">{t('till.cash')}</Table.Th>
                    <Table.Th ta="end">{t('till.countedShort')}</Table.Th>
                    <Table.Th>{t('till.difference')}</Table.Th>
                  </Table.Tr>
                </Table.Thead>
                <Table.Tbody>
                  {tills.map((x) => (
                    <Table.Tr key={x.id}>
                      <Table.Td>
                        {t('method.viaTill', { n: String(x.number) })}
                        <Text fz="xs" c="dimmed">
                          {localized(x.cashier, locale)}
                        </Text>
                      </Table.Td>
                      <Table.Td>
                        {formatDate(x.opened_at, locale)} {isolate(timeOf(x.opened_at))}
                      </Table.Td>
                      <Table.Td>
                        {x.receipts}
                        {x.first_receipt && (
                          <Text fz="xs" c="dimmed">
                            <Ltr>{`${x.first_receipt} – ${x.last_receipt}`}</Ltr>
                          </Text>
                        )}
                      </Table.Td>
                      <Table.Td ta="end">{money(x.total)}</Table.Td>
                      <Table.Td ta="end">{money(x.expected_cash)}</Table.Td>
                      <Table.Td ta="end">{x.counted_cash === null ? '—' : money(x.counted_cash)}</Table.Td>
                      <Table.Td>
                        {x.closed_at === null ? (
                          <Text c="dimmed">{t('till.stillOpen')}</Text>
                        ) : (
                          <>
                            <Text c={x.difference === 0 ? 'teal.9' : 'red'} fw={600}>
                              {x.difference === 0 ? t('till.match') : money(x.difference ?? 0)}
                            </Text>
                            {x.close_note && (
                              <Text fz="xs" c="dimmed">
                                {x.close_note}
                              </Text>
                            )}
                          </>
                        )}
                      </Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </Table.ScrollContainer>
          )}
        </Card>
      )}
    </LoadState>
  );
}
