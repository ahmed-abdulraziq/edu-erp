import { Alert, Anchor, Badge, Button, Group, Radio, Select, SimpleGrid, Stack, Table, Text, Textarea, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams, useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { money, round2 } from './money';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader, StatusBadge } from './ui';

type Profile = SisModel<'StudentProfile'>;
type Preview = SisModel<'LeavingPreview'>;

const reasons = ['relocation', 'other_school', 'financial', 'academic', 'health', 'other'] as const;
const policies = ['cancel_unissued', 'prorate_credit'] as const;

const today = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(new Date());

export function LeavePage() {
  const { studentId = '' } = useParams();
  const [params] = useSearchParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}', { params: { path: { studentId } } })), [studentId]);
  return <LoadState loaded={loaded}>{(profile) => <Leave profile={profile} withdraw={params.get('kind') !== 'transfer'} />}</LoadState>;
}

/** خروج طالب منتظم: الحساب يظهر كاملًا قبل التأكيد، والأرقام نفسها هي التي تُنفَّذ. */
function Leave({ profile, withdraw }: { profile: Profile; withdraw: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  // سياسة المدرسة تسري وحدها. ومن يصدر الإشعارات الدائنة يملك الاستثناء
  const seesFees = can(me, 'sis.fees', 'sis.fees.read');
  const decides = can(me, 'sis.fees', 'sis.fees.issue');
  const [date, setDate] = useState(today);
  const [reason, setReason] = useState<string | null>(null);
  const [policy, setPolicy] = useState<string | null>(null);
  const [note, setNote] = useState('');
  const [done, setDone] = useState<{ profile: Profile; preview: Preview | null }>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const enrolled = profile.status === 'enrolled';
  const preview = useLoad<Preview | null>(
    () =>
      seesFees && enrolled && date
        ? unwrap(staffApi.sis.GET('/students/{studentId}/leaving-fees', { params: { path: { studentId: profile.id }, query: { effective_date: date, policy: policy ?? undefined } } }))
        : Promise.resolve(null),
    [profile.id, date, policy, seesFees],
  );
  const shown = done ? done.preview : (preview.data ?? null);
  const credited = (shown?.credits.length ?? 0) > 0;
  const final = shown?.final_invoice ?? null;
  const kind = withdraw ? 'withdraw' : 'transfer';

  const save = async () => {
    setBusy(true);
    setError(undefined);
    const path = { studentId: profile.id };
    const text = note.trim() || null;
    try {
      const left = await unwrap(
        withdraw
          ? staffApi.sis.POST('/students/{studentId}/withdrawal', { params: { path }, body: { effective_date: date, reason_code: reason, fee_policy: policy, note: text } })
          : staffApi.sis.POST('/students/{studentId}/transfer', { params: { path }, body: { effective_date: date, destination_name: text, fee_policy: policy } }),
      );
      setDone({ profile: left, preview: shown });
      window.scrollTo?.({ top: 0 });
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  const enrollment = profile.enrollment;
  return (
    <Stack gap="lg">
      <div>
        <Anchor component={Link} to={`/students/${profile.id}`} fz="sm">
          {t('leave.back')}
        </Anchor>
        <PageHeader
          title={t(`leave.title.${kind}`)}
          subtitle={
            <>
              {localized(profile.legal_name, locale)} · <Ltr>{profile.student_number}</Ltr>
              {enrollment && ` · ${localized(enrollment.grade.name, locale)}${enrollment.section_code ? ` / ${enrollment.section_code}` : ''}`}
              {shown?.account && ` · ${t('leave.guardian', { name: localized(shown.account.guardian, locale) })}`}
            </>
          }
          actions={done && <StatusBadge status={done.profile.status} />}
        />
      </div>
      {done && (
        <Alert color="teal" variant="light" role="status">
          {t(final ? 'leave.doneFinal' : credited ? 'leave.doneCredit' : 'leave.done')} {done.preview && (done.preview.enrolled_siblings === 0 ? t('leave.noSiblings') : t('leave.siblings', { count: String(done.preview.enrolled_siblings) }))}
        </Alert>
      )}
      {!enrolled && !done && <Alert color="yellow">{t('leave.notEnrolled')}</Alert>}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 16, alignItems: 'flex-start' }}>
        <Stack gap="md" style={{ flex: '2 1 560px', minWidth: 0 }}>
          <Card>
            <CardTitle>{t('leave.details')}</CardTitle>
            <Stack p="lg">
              <SimpleGrid cols={{ base: 1, sm: 3 }}>
                <TextInput type="date" dir="ltr" label={t('student.leave.date')} value={date} max={today()} disabled={!!done} onChange={(e) => setDate(e.currentTarget.value)} />
                {withdraw ? (
                  <Select label={t('student.leave.reason')} disabled={!!done} data={reasons.map((r) => ({ value: r, label: t(`leaveReason.${r}`) }))} value={reason} onChange={setReason} />
                ) : (
                  <TextInput label={t('student.leave.destination')} disabled={!!done} value={note} maxLength={200} onChange={(e) => setNote(e.currentTarget.value)} />
                )}
                <div>
                  <Text fz="sm" fw={500} mb={6}>
                    {t('leave.status')}
                  </Text>
                  <StatusBadge status={withdraw ? 'withdrawn' : 'transferred_out'} />
                </div>
              </SimpleGrid>
              {withdraw && <Textarea label={t('student.leave.note')} disabled={!!done} value={note} maxLength={200} onChange={(e) => setNote(e.currentTarget.value)} />}
              {shown && decides && !done && (
                <Radio.Group label={t('leave.policy')} value={shown.policy} onChange={(v) => setPolicy(v === shown.school_policy ? null : v)}>
                  <Stack gap="xs" mt="xs">
                    {policies.map((p) => (
                      <Radio key={p} value={p} label={`${t(`student.leave.feePolicy.${p}`)}${p === shown.school_policy ? ` · ${t('leave.policy.school')}` : ''}`} />
                    ))}
                  </Stack>
                </Radio.Group>
              )}
              {shown && (
                <SimpleGrid cols={{ base: 1, sm: 3 }} spacing="sm">
                  <Fact label={t(shown.policy === shown.school_policy ? 'leave.policy.school' : 'leave.policy.exception')}>{t(`student.leave.feePolicy.${shown.policy}`)}</Fact>
                  <Fact label={t('leave.months')}>
                    {t('leave.monthsValue', { n: String(shown.months), total: String(shown.total_months) })} · {t('leave.until', { date: formatDate(shown.counted_until, locale) })}
                  </Fact>
                  <Fact label={t('leave.canceled')}>
                    {shown.canceled.length === 0 ? t('leave.canceledNone') : t('leave.canceledValue', { list: shown.canceled.map((c) => `${t('invoices.installment', { n: String(c.seq) })} (${isolate(`${c.percent}%`)})`).join(t('list.separator')) })}
                  </Fact>
                </SimpleGrid>
              )}
              {!seesFees && enrolled && (
                <Text fz="sm" c="dimmed">
                  {t('leave.policy.auto')}
                </Text>
              )}
            </Stack>
          </Card>
          {!done && <ErrorAlert error={preview.error} />}
          {shown && shown.items.length > 0 && <Items preview={shown} />}
        </Stack>
        <Stack gap="md" style={{ flex: '1 1 300px', minWidth: 0 }}>
          {shown && <Effect preview={shown} issued={!!done} />}
          <ErrorAlert error={error} />
          {enrolled && !done && (
            <Button size="lg" color={withdraw ? 'red' : undefined} loading={busy} disabled={!date || (withdraw && !reason) || (seesFees && !shown) || !!final?.problem} onClick={save}>
              {t(`leave.confirm.${kind}${final ? 'Final' : credited ? 'Credit' : ''}`)}
            </Button>
          )}
        </Stack>
      </div>
    </Stack>
  );
}

function Fact({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div style={{ background: tokens.color.surfaceMuted, borderRadius: tokens.radius.sm, padding: '12px 14px' }}>
      <Text fz="xs" c="dimmed">
        {label}
      </Text>
      <Text fz="sm" fw={600} mt={2}>
        {children}
      </Text>
    </div>
  );
}

function Items({ preview }: { preview: Preview }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const prorated = preview.policy === 'prorate_credit';
  const sum = (pick: (i: Preview['items'][number]) => number) => money(round2(preview.items.reduce((s, i) => s + pick(i), 0)));
  return (
    <Card>
      <CardTitle>{t('leave.account')}</CardTitle>
      {prorated && (
        <Text px="lg" pt="sm" fz="sm" c="dimmed">
          {t('leave.formula', { n: String(preview.months), total: String(preview.total_months) })}
        </Text>
      )}
      <Table.ScrollContainer minWidth={560}>
        <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="leaving-items">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('money.item')}</Table.Th>
              <Table.Th ta="end">{t('leave.yearly')}</Table.Th>
              <Table.Th ta="end">{t('leave.billed')}</Table.Th>
              <Table.Th ta="end">{t('leave.due')}</Table.Th>
              <Table.Th ta="end">{t('leave.creditNote')}</Table.Th>
              {preview.final_invoice && <Table.Th ta="end">{t('leave.finalInvoice')}</Table.Th>}
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {preview.items.map((i, n) => (
              <Table.Tr key={n}>
                <Table.Td>{localized(i.item, locale)}</Table.Td>
                <Table.Td ta="end">{money(i.yearly)}</Table.Td>
                <Table.Td ta="end">{money(i.billed)}</Table.Td>
                <Table.Td ta="end">{money(i.due)}</Table.Td>
                <Table.Td ta="end" fw={600}>
                  {money(i.credit)}
                </Table.Td>
                {preview.final_invoice && (
                  <Table.Td ta="end" fw={600}>
                    {money(i.invoice)}
                  </Table.Td>
                )}
              </Table.Tr>
            ))}
          </Table.Tbody>
          <Table.Tfoot>
            <Table.Tr>
              <Table.Th>{t('money.total')}</Table.Th>
              <Table.Th ta="end">{sum((i) => i.yearly)}</Table.Th>
              <Table.Th ta="end">{sum((i) => i.billed)}</Table.Th>
              <Table.Th ta="end">{sum((i) => i.due)}</Table.Th>
              <Table.Th ta="end">{sum((i) => i.credit)}</Table.Th>
              {preview.final_invoice && <Table.Th ta="end">{sum((i) => i.invoice)}</Table.Th>}
            </Table.Tr>
          </Table.Tfoot>
        </Table>
      </Table.ScrollContainer>
    </Card>
  );
}

function Effect({ preview, issued }: { preview: Preview; issued: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const row = (label: string, value: string, strong = false) => (
    <Group justify="space-between" wrap="nowrap">
      <Text fw={strong ? 700 : 400} fz="sm">
        {label}
      </Text>
      <Text fw={strong ? 700 : 600}>{value}</Text>
    </Group>
  );
  return (
    <>
      {preview.credits.map((c) => (
        <Card key={c.invoice_id}>
          <CardTitle
            actions={
              <Badge variant="light" radius="sm" color={issued ? 'teal' : 'gray'}>
                {t(issued ? 'leave.issued' : 'leave.preview')}
              </Badge>
            }
          >
            {t('leave.creditNote')}
          </CardTitle>
          <Stack p="lg" gap="xs">
            <Group justify="space-between">
              <Text fz="sm">{t('leave.onInvoice')}</Text>
              <Anchor component={Link} to={`/invoices/${c.invoice_id}`} fw={600}>
                <Ltr>{c.invoice_number}</Ltr>
              </Anchor>
            </Group>
            {row(t('leave.beforeTax'), money(c.subtotal))}
            {row(t('money.tax'), money(c.tax))}
            {row(t('money.total'), money(c.total), true)}
            <Text fz="xs" c="dimmed">
              {t('leave.reported')}
            </Text>
          </Stack>
        </Card>
      ))}
      {preview.final_invoice && (
        <Card>
          <CardTitle
            actions={
              <Badge variant="light" radius="sm" color={issued ? 'teal' : 'gray'}>
                {t(issued ? 'leave.issued' : 'leave.preview')}
              </Badge>
            }
          >
            {t('leave.finalInvoice')}
          </CardTitle>
          <Stack p="lg" gap="xs">
            {row(t('leave.beforeTax'), money(preview.final_invoice.subtotal))}
            {row(t('money.tax'), money(preview.final_invoice.tax))}
            {row(t('money.total'), money(preview.final_invoice.total), true)}
            <Text fz="xs" c="dimmed">
              {t('leave.finalNote', { date: formatDate(preview.final_invoice.due_on, locale) })}
            </Text>
            {preview.final_invoice.problem && (
              <Alert color="red" variant="light" role="alert">
                {t([`error.${preview.final_invoice.problem}`, 'error.generic'])}
              </Alert>
            )}
          </Stack>
        </Card>
      )}
      {preview.credits.length === 0 && !preview.final_invoice && (
        <Card p="lg">
          <Text fz="sm">{t(preview.policy === 'prorate_credit' ? 'leave.noCredit' : 'leave.noCreditCancel')}</Text>
        </Card>
      )}
      {preview.account && (
        <Card>
          <CardTitle>{t('leave.effect')}</CardTitle>
          <Stack p="lg" gap="xs">
            <Text fz="sm" c="dimmed">
              {localized(preview.account.guardian, locale)}
            </Text>
            {row(t('leave.paid'), money(preview.account.paid))}
            {row(t('leave.outstandingAfter'), money(preview.account.outstanding_after))}
            {row(t('leave.creditAfter'), money(preview.account.credit_after), true)}
            {preview.account.credit_after > 0 && (
              <Text fz="xs" c="dimmed">
                {t('leave.refundNote')}
              </Text>
            )}
          </Stack>
        </Card>
      )}
    </>
  );
}
