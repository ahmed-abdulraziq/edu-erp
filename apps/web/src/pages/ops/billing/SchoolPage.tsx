import { Alert, Anchor, Badge, Button, Checkbox, Collapse, Grid, Group, NumberInput, Select, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { ApiError, opsApi, unwrap, type CoreModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openFile } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money, parseMoney } from '../../staff/money';
import { BillReason, BillStatus, dayBefore, Row, StageBadge, type Bill } from '../../staff/subscription/shared';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../../staff/ui';
import { ActionModal, type Field } from './ActionModal';
import { PartyForm } from './PartyForm';

export type School = CoreModel<'OpsSubscription'>;
export const today = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());

export function SchoolPage() {
  const { tenantId = '' } = useParams();
  const loaded = useLoad(() => unwrap(opsApi.core.GET('/ops/schools/{tenantId}/subscription', { params: { path: { tenantId } } })), [tenantId]);
  return <LoadState loaded={loaded}>{(data) => <Page key={tenantId} tenantId={tenantId} first={data} />}</LoadState>;
}

function Page({ tenantId, first }: { tenantId: string; first: School }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [school, setSchool] = useState(first);
  const [editing, setEditing] = useState(false);
  const { subscription: s, contract } = school;
  const over = ['cancelled', 'terminated', 'suspended', 'read_only'].includes(s.stage.state) && s.stage.reason === 'ended';
  const signing = !s.covered_by && (!s.contracted || over) && s.stage.state !== 'terminated';
  return (
    <>
      <PageHeader
        title={localized(school.school, locale)}
        subtitle={[localized(s.plan_name, locale), t('ops.billing.students', { count: s.students.toLocaleString('en-US') }), contract && t(`ops.contract.term${contract.term_years}`, { date: formatDate(contract.starts_on, locale) })].filter(Boolean).join(' · ')}
        actions={<StageBadge state={s.stage.state} />}
      />
      {s.covered_by && (
        <Alert variant="light" color="blue" data-testid="covered-by">
          {t('ops.coveredBy')}{' '}
          <Anchor component={Link} to={`/ops/groups/${s.covered_by.tenant_id}`} fz="sm" fw={600}>
            {localized(s.covered_by.name, locale)}
          </Anchor>
        </Alert>
      )}
      <Stages school={school} tenantId={tenantId} onChanged={setSchool} />
      {(s.contracted || s.invoices.length > 0) && <Bills school={school} tenantId={tenantId} onChanged={setSchool} />}
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, md: signing ? 8 : 6 }}>
          <Stack gap="lg">
            {signing && <Contract school={school} tenantId={tenantId} onSigned={setSchool} />}
            {contract && <ContractCard contract={contract} subscription={s} />}
          </Stack>
        </Grid.Col>
        <Grid.Col span={{ base: 12, md: signing ? 4 : 6 }}>
          <Stack gap="lg">
            <Card>
              <CardTitle
                actions={
                  school.billing && (
                    <Button variant="subtle" size="compact-sm" onClick={() => setEditing((e) => !e)}>
                      {t(editing ? 'action.cancel' : 'action.edit')}
                    </Button>
                  )
                }
              >
                {t('ops.party.title')}
              </CardTitle>
              <Stack p="lg" gap="sm">
                {school.billing && !editing ? (
                  <div>
                    <Row label={t('ops.party.name')} value={school.billing.name} />
                    <Row label={t('ops.party.vat_number')} value={school.billing.vat_number ? <Ltr>{school.billing.vat_number}</Ltr> : t('ops.party.noVat')} />
                    <Row label={t('ops.party.commercial_registration')} value={<Ltr>{school.billing.commercial_registration}</Ltr>} />
                    <Row label={t('ops.party.address')} value={[school.billing.building_number, school.billing.street, school.billing.district, school.billing.city, school.billing.postal_zone].join('، ')} />
                  </div>
                ) : (
                  <PartyForm
                    party={school.billing}
                    action={t('action.save')}
                    onSubmit={async (body) => {
                      setSchool(await unwrap(opsApi.core.PUT('/ops/schools/{tenantId}/billing-details', { params: { path: { tenantId } }, body })));
                      setEditing(false);
                    }}
                  />
                )}
              </Stack>
            </Card>
            {(s.stage.state === 'cancelled' || s.stage.state === 'terminated') && (
              <Card>
                <CardTitle>{t('ops.delete.title')}</CardTitle>
                <Stack p="lg">
                  <Text fz="sm" lh={1.7}>
                    {s.stage.data_kept_until ? t('ops.delete.keptUntil', { date: formatDate(s.stage.data_kept_until, locale) }) : t('ops.delete.ended')}
                  </Text>
                  <Button component={Link} to={`/ops/schools/${tenantId}/deletion`} variant="default">
                    {t('ops.delete.open')}
                  </Button>
                </Stack>
              </Card>
            )}
          </Stack>
        </Grid.Col>
      </Grid>
    </>
  );
}

const order = ['trial', 'active', 'grace', 'read_only', 'suspended', 'cancelled'];

export function Stages({ school, tenantId, onChanged }: { school: School; tenantId: string; onChanged: (s: School) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { stage } = school.subscription;
  const [holding, setHolding] = useState(false);
  const [log, setLog] = useState(false);
  const [error, setError] = useState<unknown>();
  const hold = async (until: string | null, reason: string | null) => {
    onChanged(await unwrap(opsApi.core.PUT('/ops/schools/{tenantId}/subscription/hold', { params: { path: { tenantId } }, body: { until, reason } })));
  };
  const late = stage.state === 'grace' || stage.state === 'read_only' || stage.state === 'suspended';
  const plus = (days: number) => {
    const day = new Date(`${today()}T00:00:00Z`);
    day.setUTCDate(day.getUTCDate() + days);
    return day.toISOString().slice(0, 10);
  };
  return (
    <Card>
      <CardTitle>{t('ops.stages.title')}</CardTitle>
      <Stack p="lg" gap="md">
        <SimpleGrid cols={{ base: 2, sm: 3, md: 6 }} spacing="sm">
          {order.map((state) => (
            <div
              key={state}
              aria-current={stage.state === state ? 'step' : undefined}
              style={{ padding: 12, borderRadius: tokens.radius.md, border: `1px solid ${stage.state === state ? tokens.color.primary : tokens.color.border}`, background: stage.state === state ? tokens.color.surfaceMuted : undefined }}
            >
              <Text fw={stage.state === state ? 700 : 500} fz="sm">
                {t(`ops.state.${state}`)}
              </Text>
              <Text fz="xs" c="dimmed">
                {stage.state === state ? (stage.until ? t('ops.stages.until', { date: formatDate(stage.until, locale) }) : t('ops.stages.since', { date: formatDate(stage.since, locale) })) : t(`ops.stages.${state}`)}
              </Text>
            </div>
          ))}
        </SimpleGrid>
        {stage.hold_until && (
          <Alert variant="light" color="blue" role="status">
            {t('ops.hold.on', { date: formatDate(stage.hold_until, locale), reason: stage.hold_reason ?? '' })}
          </Alert>
        )}
        <ErrorAlert error={error} />
        <Group gap="sm">
          {late && !stage.hold_until && (
            <Button variant="default" onClick={() => setHolding(true)}>
              {t('ops.hold.set')}
            </Button>
          )}
          {stage.hold_until && (
            <Button variant="default" onClick={() => hold(null, null).catch(setError)}>
              {t('ops.hold.lift')}
            </Button>
          )}
          <Button variant="default" onClick={() => setLog((l) => !l)} aria-expanded={log}>
            {t('ops.stages.log')}
          </Button>
        </Group>
        <Collapse expanded={log}>
          {school.history.map((h) => (
            <Row key={`${h.at}${h.to}`} label={formatDate(h.at, locale)} value={`${t(`ops.state.${h.to}`, { defaultValue: h.to })} · ${t(`ops.why.${h.reason}`, { defaultValue: h.reason })}`} />
          ))}
        </Collapse>
      </Stack>
      {holding && (
        <ActionModal
          title={t('ops.hold.set')}
          text={t('ops.hold.hint')}
          action={t('action.save')}
          fields={[
            { name: 'until', label: t('ops.hold.until'), type: 'date', value: plus(14) },
            { name: 'reason', label: t('ops.reason') },
          ]}
          onSubmit={(v) => hold(v.until ?? null, v.reason ?? null)}
          onClose={() => setHolding(false)}
        />
      )}
    </Card>
  );
}

export function ContractCard({ contract, subscription }: { contract: CoreModel<'ContractView'>; subscription: School['subscription'] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card>
      <CardTitle>{t('ops.contract.title')}</CardTitle>
      <Stack p="lg" gap={0}>
        <Row label={t('ops.contract.period')} value={t('sub.period', { from: formatDate(subscription.period_start, locale), to: formatDate(dayBefore(subscription.period_end), locale) })} />
        <Row label={t('ops.contract.ends')} value={contract.ends_on ? formatDate(dayBefore(contract.ends_on), locale) : '—'} />
        <Row label={t('ops.contract.installments')} value={t(`ops.contract.pay${contract.installments}`)} />
        {subscription.discount_percent > 0 && <Row label={t('ops.contract.discount')} value={`${subscription.discount_percent}% · ${subscription.discount_reason ?? ''}`} />}
        {subscription.next && <Row label={t('sub.next.title')} value={subscription.next.renews ? t('sub.next.renew') : t('sub.next.stop')} />}
        {contract.document_ref && <Row label={t('ops.contract.document')} value={contract.document_ref} />}
        <Row label={t('ops.usage')} value={t('sub.usage.of', { used: subscription.student_usage.used.toLocaleString('en-US'), included: subscription.student_usage.included.toLocaleString('en-US') })} />
      </Stack>
    </Card>
  );
}

/** العقد وسعره يُحسبان معًا: كل تغيير يعيد السؤال، والرقم هو ما ستصدر به الفاتورة. */
function Contract({ school, tenantId, onSigned }: { school: School; tenantId: string; onSigned: (s: School) => void }) {
  const { t } = useTranslation();
  const [plan, setPlan] = useState(school.subscription.plan);
  const [students, setStudents] = useState<number | string>(school.subscription.student_usage.used || school.subscription.students || 100);
  const [starts, setStarts] = useState(today());
  const [years, setYears] = useState('1');
  const [installments, setInstallments] = useState('1');
  const [setup, setSetup] = useState(false);
  const [kind, setKind] = useState('none');
  const [percent, setPercent] = useState<number | string>(10);
  const [reason, setReason] = useState('');
  const [approver, setApprover] = useState('');
  const [document, setDocument] = useState('');
  const [quote, setQuote] = useState<CoreModel<'Quote'>>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);

  const negotiated = kind === 'negotiated';
  const body: CoreModel<'ContractRequest'> = {
    plan: kind === 'pilot' ? 'sis-complete' : plan,
    students: Number(students) || 0,
    starts_on: starts,
    term_years: Number(years),
    installments: Number(installments),
    assisted_setup: setup,
    discount_kind: kind === 'none' ? null : kind,
    discount_percent: negotiated ? Number(percent) || 0 : null,
    discount_reason: negotiated ? reason : null,
    approved_by: negotiated && approver ? approver : null,
    document_ref: document || null,
  };
  const [asked] = useDebouncedValue(JSON.stringify(body), 350);
  useEffect(() => {
    let alive = true;
    unwrap(opsApi.core.POST('/ops/schools/{tenantId}/contract/quote', { params: { path: { tenantId } }, body: JSON.parse(asked) as CoreModel<'ContractRequest'> })).then(
      (q) => alive && (setQuote(q), setError(undefined)),
      (e: unknown) => alive && (setQuote(undefined), setError(e)),
    );
    return () => {
      alive = false;
    };
  }, [asked, tenantId]);

  const wrong = error instanceof ApiError ? Object.keys(error.fields) : [];
  const bad = (field: string) => (wrong.includes(field) ? t(`ops.contract.bad.${field}`, { defaultValue: t('ops.party.check') }) : undefined);
  const sign = async () => {
    setBusy(true);
    try {
      onSigned(await unwrap(opsApi.core.POST('/ops/schools/{tenantId}/contract', { params: { path: { tenantId } }, body })));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  const current = asked === JSON.stringify(body) ? quote : undefined;
  return (
    <Card>
      <CardTitle>{t('ops.contract.new')}</CardTitle>
      <Grid p="lg" gap="xl">
        <Grid.Col span={{ base: 12, sm: 7 }}>
          <Stack gap="sm">
            <SimpleGrid cols={{ base: 1, xs: 2 }} spacing="sm">
              <Select
                label={t('ops.create.plan')}
                value={body.plan}
                disabled={kind === 'pilot'}
                allowDeselect={false}
                onChange={(v) => v && setPlan(v)}
                data={['sis-essentials', 'sis-complete'].map((code) => ({ value: code, label: t(`plan.${code}`) }))}
              />
              <NumberInput label={t('ops.contract.students')} value={students} onChange={setStudents} min={1} allowDecimal={false} thousandSeparator="," error={bad('students')} />
              <TextInput label={t('ops.contract.starts')} type="date" dir="ltr" value={starts} onChange={(e) => setStarts(e.currentTarget.value)} error={bad('starts_on')} />
              <Select label={t('ops.contract.years')} value={years} allowDeselect={false} onChange={(v) => v && setYears(v)} data={['1', '2', '3'].map((n) => ({ value: n, label: t(`ops.contract.years${n}`) }))} />
              <Select label={t('ops.contract.installments')} value={installments} allowDeselect={false} onChange={(v) => v && setInstallments(v)} data={['1', '2'].map((n) => ({ value: n, label: t(`ops.contract.pay${n}`) }))} />
              <Select label={t('ops.contract.discount')} value={kind} allowDeselect={false} onChange={(v) => v && setKind(v)} data={['none', 'pilot', 'negotiated'].map((k) => ({ value: k, label: t(`ops.contract.discount.${k}`) }))} />
              {negotiated && (
                <>
                  <NumberInput label={t('ops.contract.percent')} value={percent} onChange={setPercent} min={1} max={100} suffix="%" error={bad('discount_percent')} />
                  <TextInput label={t('ops.reason')} value={reason} onChange={(e) => setReason(e.currentTarget.value)} error={reason ? bad('discount_reason') : undefined} />
                  {Number(percent) > 15 && <TextInput label={t('ops.contract.approver')} description={t('ops.contract.approverHint')} value={approver} onChange={(e) => setApprover(e.currentTarget.value)} />}
                </>
              )}
              <TextInput label={t('ops.contract.document')} value={document} onChange={(e) => setDocument(e.currentTarget.value)} />
            </SimpleGrid>
            <Checkbox label={t('ops.contract.setup')} checked={setup} onChange={(e) => setSetup(e.currentTarget.checked)} />
          </Stack>
        </Grid.Col>
        <Grid.Col span={{ base: 12, sm: 5 }}>
          <Stack gap="sm">
            {current ? (
              <QuoteView quote={current} />
            ) : (
              <Text fz="sm" c="dimmed">
                {t(wrong.length > 0 ? 'ops.quote.complete' : 'ops.quote.counting')}
              </Text>
            )}
            {wrong.length === 0 && <ErrorAlert error={error} />}
            {!school.billing && (
              <Text fz="sm" c="orange.8">
                {t('error.billing_details_missing')}
              </Text>
            )}
            <Button loading={busy} disabled={!current || !school.billing} onClick={sign}>
              {t('ops.contract.sign')}
            </Button>
          </Stack>
        </Grid.Col>
      </Grid>
    </Card>
  );
}

/** السعر سطرًا سطرًا كما ستصدر به الفاتورة. */
export function QuoteView({ quote }: { quote: CoreModel<'Quote'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <div data-testid="quote">
      <Row label={t('ops.quote.list')} value={money(quote.list)} />
      {quote.discount > 0 && <Row label={t('ops.quote.discount', { percent: String(quote.discount_percent) })} value={money(-quote.discount)} />}
      {quote.setup > 0 && <Row label={t('ops.contract.setup')} value={money(quote.setup)} />}
      <Row label={t('ops.quote.net')} value={money(quote.net)} />
      <Row label={t('ops.quote.tax')} value={money(quote.tax)} />
      <Row label={t('ops.quote.total')} value={t('money.sar', { amount: money(quote.total) })} strong />
      {quote.invoices.length > 1 && (
        <Text fz="xs" c="dimmed" mt="xs">
          {quote.invoices.map((i) => t('ops.quote.part', { amount: money(i.total), date: formatDate(i.due_on, locale) })).join('، ')}
        </Text>
      )}
    </div>
  );
}

type Action = { kind: 'transfer' | 'credit' | 'refund'; bill: Bill };

export function Bills({ school, tenantId, onChanged }: { school: School; tenantId: string; onChanged: (s: School) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [action, setAction] = useState<Action>();
  const [error, setError] = useState<unknown>();
  const { invoices } = school.subscription;
  const path = (id: string) => ({ path: { tenantId, id } });
  const pdf = (id: string, number: string, note?: string) =>
    openFile(unwrap(opsApi.core.GET('/ops/schools/{tenantId}/invoices/{id}/pdf', { params: { ...path(id), query: { note } }, parseAs: 'blob' })) as unknown as Promise<Blob>, `${number}.pdf`).catch(setError);
  const resubmit = async (id: string) => {
    setError(undefined);
    try {
      onChanged(await unwrap(opsApi.core.POST('/ops/schools/{tenantId}/invoices/{id}/resubmit', { params: path(id) })));
    } catch (e) {
      setError(e);
    }
  };
  return (
    <Card>
      <CardTitle>{t('ops.bills.title')}</CardTitle>
      <ErrorAlert error={error} />
      {invoices.length === 0 ? (
        <Text p="lg" c="dimmed">
          {t('sub.bills.empty')}
        </Text>
      ) : (
        <Table.ScrollContainer minWidth={760}>
          <Table verticalSpacing="sm" horizontalSpacing="md" data-testid="bills">
            <Table.Thead bg={tokens.color.surfaceMuted}>
              <Table.Tr>
                <Table.Th>{t('sub.col.number')}</Table.Th>
                <Table.Th>{t('sub.col.for')}</Table.Th>
                <Table.Th>{t('sub.col.total')}</Table.Th>
                <Table.Th>{t('ops.bills.paid')}</Table.Th>
                <Table.Th>{t('ops.bills.authority')}</Table.Th>
                <Table.Th>{t('sub.col.status')}</Table.Th>
                <Table.Th />
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {invoices.map((b) => (
                <Table.Tr key={b.id}>
                  <Table.Td style={{ whiteSpace: 'nowrap' }}>
                    <Ltr>{b.number}</Ltr>
                    {b.credit_notes.map((n) => (
                      <Text key={n.id} fz="xs">
                        <Button variant="subtle" size="compact-xs" px={0} disabled={n.clearance !== 'cleared'} onClick={() => pdf(b.id, n.number, n.id)}>
                          {t('sub.bill.note', { number: n.number, amount: money(n.total) })}
                        </Button>
                      </Text>
                    ))}
                  </Table.Td>
                  <Table.Td miw={170}>
                    <BillReason bill={b} />
                  </Table.Td>
                  <Table.Td>{money(b.total)}</Table.Td>
                  <Table.Td>
                    {money(b.paid)}
                    {b.payments.map((p) => (
                      <Text key={`${p.reference}${p.received_on}`} fz="xs" c="dimmed">
                        {t(`ops.method.${p.method}`)} · {formatDate(p.received_on, locale)}
                      </Text>
                    ))}
                  </Table.Td>
                  <Table.Td>
                    <Clearance bill={b} />
                  </Table.Td>
                  <Table.Td>
                    <BillStatus bill={b} />
                  </Table.Td>
                  <Table.Td>
                    <Group gap="xs" justify="flex-end">
                      {b.outstanding > 0 && b.clearance === 'cleared' && (
                        <Button size="compact-sm" variant="default" onClick={() => setAction({ kind: 'transfer', bill: b })}>
                          {t('ops.transfer.record')}
                        </Button>
                      )}
                      {b.refundable > 0 && (
                        <Button size="compact-sm" variant="default" color="orange" onClick={() => setAction({ kind: 'refund', bill: b })}>
                          {t('ops.refund.record')}
                        </Button>
                      )}
                      {b.clearance === 'rejected' && (
                        <Button size="compact-sm" onClick={() => resubmit(b.id)}>
                          {t('ops.bills.resubmit')}
                        </Button>
                      )}
                      {b.clearance === 'cleared' && (
                        <>
                          <Button size="compact-sm" variant="default" onClick={() => pdf(b.id, b.number)} aria-label={t('sub.bill.open', { number: b.number })}>
                            PDF
                          </Button>
                          {b.credited < b.total && (
                            <Button size="compact-sm" variant="subtle" color="gray" onClick={() => setAction({ kind: 'credit', bill: b })}>
                              {t('ops.credit.issue')}
                            </Button>
                          )}
                        </>
                      )}
                    </Group>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
      {action && <BillAction action={action} tenantId={tenantId} onChanged={onChanged} onClose={() => setAction(undefined)} />}
    </Card>
  );
}

function Clearance({ bill }: { bill: Bill }) {
  const { t } = useTranslation();
  const color = { cleared: 'teal', pending: 'yellow', rejected: 'red' }[bill.clearance] ?? 'gray';
  return (
    <>
      <Badge variant="light" color={color} radius="sm" tt="none" miw="max-content">
        {t(`ops.clearance.${bill.clearance}`)}
      </Badge>
      {bill.clearance_problem && (
        <Text fz="xs" c="dimmed" maw={220} dir="auto" style={{ overflowWrap: 'anywhere' }}>
          {bill.clearance_problem}
        </Text>
      )}
    </>
  );
}

function BillAction({ action: { kind, bill }, tenantId, onChanged, onClose }: { action: Action; tenantId: string; onChanged: (s: School) => void; onClose: () => void }) {
  const { t } = useTranslation();
  const params = { path: { tenantId, id: bill.id } };
  const plain = (n: number) => n.toFixed(2);
  const amountOf = (text: string | undefined) => {
    const amount = parseMoney(text ?? '');
    if (!amount) throw new ApiError(400, 'amount_invalid');
    return amount;
  };
  const reference: Field = { name: 'reference', label: t('ops.transfer.reference'), dir: 'ltr' };
  const forms: Record<Action['kind'], { fields: Field[]; danger?: boolean; submit: (v: Record<string, string>) => Promise<School> }> = {
    transfer: {
      fields: [{ name: 'amount', label: t('money.amount'), type: 'money', value: plain(bill.outstanding) }, reference, { name: 'on', label: t('ops.transfer.on'), type: 'date', value: today() }, { name: 'note', label: t('ops.transfer.note'), optional: true }],
      submit: (v) => unwrap(opsApi.core.POST('/ops/schools/{tenantId}/invoices/{id}/transfer', { params, body: { amount: amountOf(v.amount), reference: v.reference!, received_on: v.on!, note: v.note || null } })),
    },
    refund: {
      fields: [{ name: 'amount', label: t('money.amount'), type: 'money', value: plain(bill.refundable) }, reference, { name: 'on', label: t('ops.refund.on'), type: 'date', value: today() }],
      submit: (v) => unwrap(opsApi.core.POST('/ops/schools/{tenantId}/invoices/{id}/refund', { params, body: { amount: amountOf(v.amount), reference: v.reference!, transferred_on: v.on! } })),
    },
    credit: {
      danger: true,
      fields: [
        { name: 'amount', label: t('ops.credit.amount'), type: 'money', optional: true, hint: t('ops.credit.amountHint', { amount: money(bill.total - bill.credited) }) },
        { name: 'reason', label: t('ops.credit.reason') },
        { name: 'reasonEn', label: t('ops.credit.reasonEn'), optional: true, dir: 'ltr' },
      ],
      submit: (v) => unwrap(opsApi.core.POST('/ops/schools/{tenantId}/invoices/{id}/credit', { params, body: { amount: v.amount ? amountOf(v.amount) : null, reason: v.reason!, reason_en: v.reasonEn || null } })),
    },
  };
  const form = forms[kind];
  return (
    <ActionModal
      title={t(`ops.${kind}.title`, { number: `\u2066${bill.number}\u2069` })}
      text={t(`ops.${kind}.text`)}
      fields={form.fields}
      danger={form.danger}
      action={t(`ops.${kind}.confirm`)}
      onSubmit={async (v) => onChanged(await form.submit(v))}
      onClose={onClose}
    />
  );
}
