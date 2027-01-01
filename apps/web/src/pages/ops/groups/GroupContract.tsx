import { Alert, Button, Checkbox, Grid, NumberInput, Select, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { ApiError, opsApi, unwrap, type CoreModel } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../../staff/money';
import { dayBefore, Row } from '../../staff/subscription/shared';
import { Card, CardTitle, formatDate } from '../../staff/ui';
import { QuoteView, today } from '../billing/SchoolPage';
import type { ContractPage } from './GroupPage';

type Request = CoreModel<'GroupContractRequest'>;
interface Terms {
  included: boolean;
  students: number | string;
  setup: boolean;
}

const expected = (s: ContractPage['schools'][number]) => s.enrolled || s.expected || 100;

/** العقد على مجموع طلاب المدارس المختارة: السعر، وحصة كل مدرسة، وما كانت تدفعه وحدها. */
export function GroupContract({ groupId, page, onSigned }: { groupId: string; page: ContractPage; onSigned: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [terms, setTerms] = useState<Record<string, Terms>>(() => Object.fromEntries(page.schools.map((s) => [s.tenant_id, { included: !s.own_contract_until, students: expected(s), setup: false }])));
  const [v, setV] = useState({ plan: 'sis-complete', starts: today(), years: '1', installments: '1', kind: 'none', percent: 10 as number | string, reason: '', approver: '', document: '' });
  const [quote, setQuote] = useState<{ of: string; is: CoreModel<'GroupQuote'> }>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const set = (id: string, patch: Partial<Terms>) => setTerms((old) => ({ ...old, [id]: { ...old[id]!, ...patch } }));
  const chosen = page.schools.filter((s) => terms[s.tenant_id]?.included);
  const negotiated = v.kind === 'negotiated';
  const body: Request = {
    plan: v.plan,
    schools: chosen.map((s) => ({ tenant_id: s.tenant_id, students: Number(terms[s.tenant_id]!.students) || 0, assisted_setup: terms[s.tenant_id]!.setup })),
    starts_on: v.starts,
    term_years: Number(v.years),
    installments: Number(v.installments),
    discount_kind: negotiated ? 'negotiated' : null,
    discount_percent: negotiated ? Number(v.percent) || 0 : null,
    discount_reason: negotiated ? v.reason : null,
    approved_by: negotiated && v.approver ? v.approver : null,
    document_ref: v.document || null,
  };
  const text = JSON.stringify(body);
  const [asked] = useDebouncedValue(text, 350);
  useEffect(() => {
    const request = JSON.parse(asked) as Request;
    if (request.schools!.length === 0) return;
    let alive = true;
    unwrap(opsApi.core.POST('/ops/groups/{groupId}/contract/quote', { params: { path: { groupId } }, body: request })).then(
      (q) => alive && (setQuote({ of: asked, is: q }), setError(undefined)),
      (e: unknown) => alive && (setQuote(undefined), setError(e)),
    );
    return () => {
      alive = false;
    };
  }, [asked, groupId]);
  const wrong = error instanceof ApiError ? Object.keys(error.fields) : [];
  const bad = (field: string) => (wrong.includes(field) ? t(`ops.contract.bad.${field}`, { defaultValue: t('ops.party.check') }) : undefined);
  const current = quote?.of === text ? quote.is : undefined;
  const shares = new Map(current?.schools.map((s) => [s.tenant_id, s]));
  const sign = async () => {
    setBusy(true);
    try {
      await unwrap(opsApi.core.POST('/ops/groups/{groupId}/contract', { params: { path: { groupId } }, body }));
      onSigned();
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Card>
      <CardTitle>{t('ops.contract.new')}</CardTitle>
      <Table.ScrollContainer minWidth={680}>
        <Table verticalSpacing="xs" horizontalSpacing="md" data-testid="group-quote">
          <Table.Thead bg={tokens.color.surfaceMuted}>
            <Table.Tr>
              <Table.Th>{t('ops.group.inContract')}</Table.Th>
              <Table.Th>{t('ops.contract.students')}</Table.Th>
              <Table.Th>{t('ops.group.setup')}</Table.Th>
              <Table.Th>{t('ops.group.share')}</Table.Th>
              <Table.Th>{t('ops.group.alone')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {page.schools.map((s) => {
              const name = localized(s.name, locale);
              const row = terms[s.tenant_id]!;
              const share = shares.get(s.tenant_id);
              return (
                <Table.Tr key={s.tenant_id}>
                  <Table.Td>
                    <Checkbox checked={row.included} disabled={!!s.own_contract_until} onChange={(e) => set(s.tenant_id, { included: e.currentTarget.checked })} label={name} description={s.own_contract_until ? t('ops.group.own', { date: formatDate(dayBefore(s.own_contract_until), locale) }) : undefined} />
                  </Table.Td>
                  <Table.Td>
                    <NumberInput aria-label={t('ops.group.studentsOf', { school: name })} value={row.students} onChange={(n) => set(s.tenant_id, { students: n })} min={1} allowDecimal={false} thousandSeparator="," disabled={!row.included} w={110} />
                  </Table.Td>
                  <Table.Td>
                    <Checkbox aria-label={t('ops.group.setupOf', { school: name })} checked={row.setup} disabled={!row.included} onChange={(e) => set(s.tenant_id, { setup: e.currentTarget.checked })} />
                  </Table.Td>
                  <Table.Td fw={600}>{share ? money(share.share) : '—'}</Table.Td>
                  <Table.Td c="dimmed">{share ? money(share.alone) : '—'}</Table.Td>
                </Table.Tr>
              );
            })}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
      <Grid p="lg" gap="xl">
        <Grid.Col span={{ base: 12, sm: 7 }}>
          <SimpleGrid cols={{ base: 1, xs: 2 }} spacing="sm">
            <Select label={t('ops.create.plan')} value={v.plan} allowDeselect={false} onChange={(plan) => plan && setV({ ...v, plan })} data={['sis-essentials', 'sis-complete'].map((code) => ({ value: code, label: t(`plan.${code}`) }))} />
            <TextInput label={t('ops.contract.starts')} type="date" dir="ltr" value={v.starts} onChange={(e) => setV({ ...v, starts: e.currentTarget.value })} error={bad('starts_on')} />
            <Select label={t('ops.contract.years')} value={v.years} allowDeselect={false} onChange={(years) => years && setV({ ...v, years })} data={['1', '2', '3'].map((n) => ({ value: n, label: t(`ops.contract.years${n}`) }))} />
            <Select label={t('ops.contract.installments')} value={v.installments} allowDeselect={false} onChange={(installments) => installments && setV({ ...v, installments })} data={['1', '2'].map((n) => ({ value: n, label: t(`ops.contract.pay${n}`) }))} />
            <Select label={t('ops.contract.discount')} value={v.kind} allowDeselect={false} onChange={(kind) => kind && setV({ ...v, kind })} data={['none', 'negotiated'].map((k) => ({ value: k, label: t(`ops.contract.discount.${k}`) }))} />
            {negotiated && (
              <>
                <NumberInput label={t('ops.contract.percent')} value={v.percent} onChange={(percent) => setV({ ...v, percent })} min={1} max={100} suffix="%" error={bad('discount_percent')} />
                <TextInput label={t('ops.reason')} value={v.reason} onChange={(e) => setV({ ...v, reason: e.currentTarget.value })} error={v.reason ? bad('discount_reason') : undefined} />
                {Number(v.percent) > 15 && <TextInput label={t('ops.contract.approver')} description={t('ops.contract.approverHint')} value={v.approver} onChange={(e) => setV({ ...v, approver: e.currentTarget.value })} />}
              </>
            )}
            <TextInput label={t('ops.contract.document')} value={v.document} onChange={(e) => setV({ ...v, document: e.currentTarget.value })} />
          </SimpleGrid>
        </Grid.Col>
        <Grid.Col span={{ base: 12, sm: 5 }}>
          <Stack gap="sm">
            {current ? (
              <>
                <QuoteView quote={current.quote} />
                {current.alone_total > current.quote.net - current.quote.setup && (
                  <Text fz="sm" c="dimmed">
                    {t('ops.group.saving', { alone: money(current.alone_total), less: money(current.alone_total - (current.quote.net - current.quote.setup)) })}
                  </Text>
                )}
              </>
            ) : (
              <Text fz="sm" c="dimmed">
                {t(chosen.length === 0 ? 'ops.group.choose' : wrong.length > 0 ? 'ops.quote.complete' : 'ops.quote.counting')}
              </Text>
            )}
            {wrong.length === 0 && <ErrorAlert error={error} />}
            {!page.billing && (
              <Text fz="sm" c="orange.8">
                {t('error.billing_details_missing')}
              </Text>
            )}
            <Button loading={busy} disabled={!current || !page.billing || chosen.length === 0} onClick={sign}>
              {t('ops.contract.sign')}
            </Button>
          </Stack>
        </Grid.Col>
      </Grid>
    </Card>
  );
}

/** مدرسة في المجموعة لا يغطيها العقد القائم: تدخله الآن بفرق السعر على ما بقي من السنة. */
export function AddToContract({ groupId, page, onAdded }: { groupId: string; page: ContractPage; onAdded: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const covered = new Set(page.subscription?.schools.map((s) => s.tenant_id));
  const free = page.schools.filter((s) => !covered.has(s.tenant_id) && !s.own_contract_until);
  const [school, setSchool] = useState<string | null>(null);
  const [students, setStudents] = useState<number | string>('');
  const [offer, setOffer] = useState<CoreModel<'JoinOffer'>>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  if (free.length === 0) return null;
  const body = { tenant_id: school, students: Number(students) || 0, assisted_setup: false };
  const run = async (work: () => Promise<void>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const change = (patch: { school?: string | null; students?: number | string }) => {
    setOffer(undefined);
    if (patch.school !== undefined) {
      setSchool(patch.school);
      setStudents(expected(free.find((s) => s.tenant_id === patch.school)!));
    }
    if (patch.students !== undefined) setStudents(patch.students);
  };
  return (
    <Card>
      <CardTitle>{t('ops.group.add')}</CardTitle>
      <Stack p="lg">
        <SimpleGrid cols={{ base: 1, xs: 2 }}>
          <Select label={t('ops.col.school')} data={free.map((s) => ({ value: s.tenant_id, label: localized(s.name, locale) }))} value={school} onChange={(v) => change({ school: v })} allowDeselect={false} />
          <NumberInput label={t('ops.contract.students')} value={students} onChange={(v) => change({ students: v })} min={1} allowDecimal={false} thousandSeparator="," disabled={!school} />
        </SimpleGrid>
        {offer && (
          <div data-testid="join-offer">
            <Row label={t('ops.join.students')} value={offer.students.toLocaleString('en-US')} />
            <Row label={t('ops.join.year')} value={t('ops.join.fromTo', { from: money(offer.total_before), to: money(offer.total_after) })} />
            <Row label={t('sub.upgrade.months')} value={offer.months_left} />
            <Row label={t('ops.quote.net')} value={money(offer.net)} />
            <Row label={t('ops.quote.tax')} value={money(offer.tax)} />
            <Row label={t('ops.quote.total')} value={t('money.sar', { amount: money(offer.total) })} strong />
          </div>
        )}
        {offer && offer.total === 0 && <Alert variant="light">{t('ops.join.free')}</Alert>}
        <ErrorAlert error={error} />
        {offer ? (
          <Button
            loading={busy}
            onClick={() =>
              run(async () => {
                await unwrap(opsApi.core.POST('/ops/groups/{groupId}/contract/schools', { params: { path: { groupId } }, body }));
                onAdded();
              })
            }
          >
            {t('ops.join.sign')}
          </Button>
        ) : (
          <Button variant="default" loading={busy} disabled={!school || !(Number(students) >= 1)} onClick={() => run(async () => setOffer(await unwrap(opsApi.core.POST('/ops/groups/{groupId}/contract/schools/quote', { params: { path: { groupId } }, body }))))}>
            {t('ops.join.price')}
          </Button>
        )}
      </Stack>
    </Card>
  );
}
