import { Alert, Anchor, Badge, Button, Group, Modal, NumberInput, Select, SimpleGrid, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { money, round2 } from './money';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr } from './ui';

type StudentFees = SisModel<'StudentFees'>;

/** حصة الطالب من كل قسط (الصادر كما صدر، والقادم كما سيصدر)، وخطته، وخصوماته. */
export function StudentFeesTab({ studentId }: { studentId: string }) {
  const { t } = useTranslation();
  const loaded = useLoad(async () => {
    try {
      return await unwrap(staffApi.sis.GET('/students/{studentId}/fees', { params: { path: { studentId } } }));
    } catch (e) {
      if (e instanceof ApiError && e.status === 404) return null; // لا قيد له في عام مفتوح أو مخطط
      throw e;
    }
  }, [studentId]);
  const [current, setCurrent] = useState<StudentFees>();
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const fees = current?.student_id === studentId ? current : first;
        return fees ? <Fees fees={fees} onChange={setCurrent} /> : <Text c="dimmed">{t('studentFees.none')}</Text>;
      }}
    </LoadState>
  );
}

function Fees({ fees, onChange }: { fees: StudentFees; onChange: (f: StudentFees) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const editable = can(me, 'sis.fees', 'sis.fees.manage');
  const collects = can(me, 'sis.fees', 'sis.fees.collect');
  const [error, setError] = useState<unknown>();
  const path = { studentId: fees.student_id };
  const run = async (call: () => Promise<StudentFees>) => {
    setError(undefined);
    try {
      onChange(await call());
      return true;
    } catch (e) {
      setError(e);
      return false;
    }
  };
  const defaultPlan = fees.plans.find((p) => p.is_default);

  return (
    <Stack gap="lg">
      <ErrorAlert error={error} />
      {!fees.payer && (
        <Alert color="yellow" variant="light">
          {t('studentFees.noPayer')}
        </Alert>
      )}
      <SimpleGrid cols={{ base: 1, sm: 2 }} style={{ alignItems: 'start' }}>
        <Card>
          <CardTitle>{t('studentFees.year', { year: isolate(fees.year_code) })}</CardTitle>
          <Stack p="lg" gap="sm">
            <Group justify="space-between">
              <Text c="dimmed">{t('studentFees.payer')}</Text>
              <Group gap="sm">
                <Text fw={600}>{fees.payer ? localized(fees.payer, locale) : '—'}</Text>
                {fees.payer_id && collects && (
                  <Button component={Link} to={`/collect?guardian=${fees.payer_id}`} size="compact-sm">
                    {t('collect.family')}
                  </Button>
                )}
              </Group>
            </Group>
            <Group justify="space-between">
              <Text c="dimmed">{t('studentFees.taxRule')}</Text>
              <Text fw={600}>{t(fees.is_saudi ? 'studentFees.saudi' : 'studentFees.nonSaudi')}</Text>
            </Group>
            <Group justify="space-between">
              <Text c="dimmed">{t('studentFees.yearTotal')}</Text>
              <Text fw={700}>{t('money.sar', { amount: money(fees.year_total) })}</Text>
            </Group>
            <Select
              label={t('studentFees.plan')}
              description={fees.plan_locked ? t('studentFees.planLocked') : undefined}
              allowDeselect={false}
              disabled={!editable || fees.plan_locked}
              data={fees.plans.map((p) => ({ value: p.id, label: p.is_default ? `${localized(p.name, locale)} · ${t('feeSetup.plan.default')}` : localized(p.name, locale) }))}
              value={fees.plan_id ?? defaultPlan?.id ?? null}
              onChange={(v) => v && run(() => unwrap(staffApi.sis.PUT('/students/{studentId}/fees/plan', { params: { path }, body: { plan_id: v } })))}
            />
          </Stack>
        </Card>
        <Card>
          <CardTitle actions={editable && fees.grantable.length > 0 && <Grant fees={fees} onChange={onChange} />}>{t('studentFees.discounts')}</CardTitle>
          <Stack p="lg" gap="sm">
            {fees.sibling_rank != null && fees.sibling_rank > 0 && (
              <Group justify="space-between">
                <Text>{fees.sibling_discount ? localized(fees.sibling_discount, locale) : t('studentFees.noSibling')}</Text>
                <Badge variant="light" color="gray">
                  {t('student.profile.siblingRank', { rank: String(fees.sibling_rank) })}
                </Badge>
              </Group>
            )}
            {fees.discounts.map((d) => (
              <Group key={d.id} justify="space-between">
                <div>
                  <Text fw={600}>
                    {localized(d.name, locale)} · {d.calc === 'percent' ? isolate(`${d.value}%`) : t('money.sar', { amount: money(d.value ?? 0) })}
                  </Text>
                  <Text fz="xs" c="dimmed">
                    {t('studentFees.grantedOn', { date: formatDate(d.approved_at, locale) })}
                  </Text>
                </div>
                {editable && (
                  <Button
                    variant="subtle"
                    color="red"
                    size="compact-sm"
                    aria-label={`${t('studentFees.revoke')}: ${localized(d.name, locale)}`}
                    onClick={() => run(() => unwrap(staffApi.sis.DELETE('/students/{studentId}/fees/discounts/{discountId}', { params: { path: { ...path, discountId: d.id } } })))}
                  >
                    {t('studentFees.revoke')}
                  </Button>
                )}
              </Group>
            ))}
            <Text fz="sm" c="dimmed">
              {t('studentFees.discountNote')}
            </Text>
          </Stack>
        </Card>
      </SimpleGrid>

      {fees.installments.length === 0 && <Text c="dimmed">{t('invoices.blocked.no_structure')}</Text>}
      {fees.installments.map((x) => {
        const sum = (pick: (l: (typeof x.lines)[number]) => number) => round2(x.lines.reduce((s, l) => s + pick(l), 0));
        return (
          <Card key={x.seq}>
            <CardTitle
              actions={
                x.invoice_id ? (
                  <Anchor component={Link} to={`/invoices/${x.invoice_id}`}>
                    <Ltr>{x.invoice_number}</Ltr>
                  </Anchor>
                ) : (
                  <Badge variant="light" color="gray">
                    {t('studentFees.notIssued')}
                  </Badge>
                )
              }
            >
              {t('invoices.installment', { n: String(x.seq) })} · {formatDate(x.due_on, locale)}
            </CardTitle>
            <Table.ScrollContainer minWidth={620}>
              <Table verticalSpacing="xs" horizontalSpacing="lg">
                <Table.Thead>
                  <Table.Tr>
                    <Table.Th w="34%">{t('money.item')}</Table.Th>
                    <Table.Th>{t('money.amount')}</Table.Th>
                    <Table.Th>{t('money.discount')}</Table.Th>
                    <Table.Th>{t('money.tax')}</Table.Th>
                    <Table.Th>{t('money.total')}</Table.Th>
                  </Table.Tr>
                </Table.Thead>
                <Table.Tbody>
                  {x.lines.map((l, i) => (
                    <Table.Tr key={i}>
                      <Table.Td>{localized(l.item, locale)}</Table.Td>
                      <Table.Td>{money(l.amount)}</Table.Td>
                      <Table.Td>
                        {l.discount > 0 ? money(-l.discount) : '—'}
                        {l.discounts.length > 0 && (
                          <Text fz="xs" c="dimmed">
                            {l.discounts.map((d) => localized(d, locale)).join(t('list.separator'))}
                          </Text>
                        )}
                      </Table.Td>
                      <Table.Td>
                        {money(l.tax)}{' '}
                        <Text span fz="xs" c="dimmed">
                          <Ltr>{`${l.tax_rate}%`}</Ltr>
                        </Text>
                      </Table.Td>
                      <Table.Td>{money(round2(l.net + l.tax))}</Table.Td>
                    </Table.Tr>
                  ))}
                  <Table.Tr>
                    <Table.Td fw={700}>{t('money.total')}</Table.Td>
                    <Table.Td fw={700}>{money(sum((l) => l.amount))}</Table.Td>
                    <Table.Td fw={700}>{money(-sum((l) => l.discount) || 0)}</Table.Td>
                    <Table.Td fw={700}>{money(sum((l) => l.tax))}</Table.Td>
                    <Table.Td fw={700}>{money(x.total)}</Table.Td>
                  </Table.Tr>
                </Table.Tbody>
              </Table>
            </Table.ScrollContainer>
          </Card>
        );
      })}
    </Stack>
  );
}

function Grant({ fees, onChange }: { fees: StudentFees; onChange: (f: StudentFees) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [opened, setOpened] = useState(false);
  const [code, setCode] = useState<string | null>(null);
  const [value, setValue] = useState<number | null>(null);
  const [error, setError] = useState<unknown>();
  const type = fees.grantable.find((g) => g.code === code);
  const save = async () => {
    try {
      onChange(await unwrap(staffApi.sis.POST('/students/{studentId}/fees/discounts', { params: { path: { studentId: fees.student_id } }, body: { type_code: code!, value: type?.needs_value ? value : null } })));
      setOpened(false);
    } catch (e) {
      setError(e);
    }
  };
  return (
    <>
      <Button
        variant="light"
        size="compact-sm"
        onClick={() => {
          setCode(null);
          setValue(null);
          setError(undefined);
          setOpened(true);
        }}
      >
        {t('studentFees.grant')}
      </Button>
      <Modal opened={opened} onClose={() => setOpened(false)} title={t('studentFees.grant')}>
        <Stack>
          <Select
            label={t('feeSetup.discount.type')}
            value={code}
            onChange={setCode}
            data={fees.grantable.map((g) => ({ value: g.code, label: g.value == null ? localized(g.name, locale) : `${localized(g.name, locale)} · ${isolate(g.calc === 'percent' ? `${g.value}%` : money(g.value))}` }))}
          />
          {type?.needs_value && <NumberInput label={t('studentFees.decided')} min={0} max={type.calc === 'percent' ? 100 : undefined} decimalScale={2} suffix={type.calc === 'percent' ? '%' : undefined} value={value ?? ''} onChange={(v) => setValue(v === '' ? null : Number(v))} />}
          <Text fz="sm" c="dimmed">
            {t('studentFees.grantNote')}
          </Text>
          <ErrorAlert error={error} />
          <Button onClick={save} disabled={!type || (type.needs_value && !value)}>
            {t('studentFees.grantYes')}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}
