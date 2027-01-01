import { Alert, Badge, Button, Checkbox, Group, Modal, MultiSelect, NumberInput, Paper, Radio, SegmentedControl, Select, SimpleGrid, Stack, Switch, Table, Tabs, Text, TextInput } from '@mantine/core';
import { Fragment, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { EInvoiceSettings } from './EInvoiceSettings';
import { GatewaySettings } from './GatewaySettings';
import { FeeYear } from './FeeYear';
import { money } from './money';
import { can, useMe, wholeSchool } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, PageHeader } from './ui';

type FeeSetup = SisModel<'FeeSetup'>;
type FeeItem = SisModel<'FeeItem'>;
type DiscountType = SisModel<'DiscountType'>;
type Plan = SisModel<'InstallmentPlan'>;

const toNumber = (v: string | number): number | null => (v === '' ? null : Number(v));
const nameReady = (n: { ar?: string | null; en?: string | null }) => !!(n.ar?.trim() || n.en?.trim());
/** رمز ثابت لما تضيفه المدرسة: لا يراه أحد، ولا يتغير إن تغيّر الاسم. */
const newCode = (prefix: string, taken: string[]) => {
  for (let i = 1; ; i++) if (!taken.includes(`${prefix}_${i}`)) return `${prefix}_${i}`;
};

/** إعداد الرسوم، والربط مع منصة فاتورة: تبويبان لعام واحد. */
export function FeeSetupPage() {
  const { t } = useTranslation();
  const me = useMe();
  const manages = can(me, 'sis.fees', 'sis.fees.manage');
  const [params] = useSearchParams();
  return (
    <FeeYear>
      {(yearId, picker) => (
        <Tabs defaultValue={params.get('tab') ?? 'fees'} keepMounted={false}>
          <Tabs.List mb="lg">
            <Tabs.Tab value="fees">{t('feeSetup.tab.fees')}</Tabs.Tab>
            {wholeSchool(me, 'sis.fees.read') && <Tabs.Tab value="einvoice">{t('feeSetup.tab.einvoice')}</Tabs.Tab>}
            {manages && <Tabs.Tab value="gateway">{t('feeSetup.tab.gateway')}</Tabs.Tab>}
          </Tabs.List>
          <Tabs.Panel value="fees">
            <Setup key={yearId} yearId={yearId} picker={picker} />
          </Tabs.Panel>
          <Tabs.Panel value="einvoice">
            <EInvoiceSettings />
          </Tabs.Panel>
          <Tabs.Panel value="gateway">
            <GatewaySettings />
          </Tabs.Panel>
        </Tabs>
      )}
    </FeeYear>
  );
}

function Setup({ yearId, picker }: { yearId: string; picker: React.ReactNode }) {
  const path = { params: { path: { yearId } } };
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/years/{yearId}/setup', path)), [yearId]);
  const [saved, setSaved] = useState<FeeSetup>();
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const current = saved ?? first;
        return <SetupForm key={current.version} setup={current} justSaved={!!saved} picker={picker} onSaved={setSaved} />;
      }}
    </LoadState>
  );
}

function SetupForm({ setup, justSaved, picker, onSaved }: { setup: FeeSetup; justSaved: boolean; picker: React.ReactNode; onSaved: (s: FeeSetup) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [draft, setDraft] = useState(setup);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const [raising, setRaising] = useState(false);
  const editable = can(me, 'sis.fees', 'sis.fees.manage') && setup.year_status !== 'closed';
  const dirty = draft !== setup;
  const change = (part: Partial<FeeSetup>) => setDraft({ ...draft, ...part });
  const option = (part: Partial<FeeSetup['options']>) => change({ options: { ...draft.options, ...part } });

  const save = async (approve: boolean, confirm_raise = false) => {
    setBusy(true);
    setRaising(false);
    setError(undefined);
    try {
      const { version, options, items, grades, discount_types, plans } = draft;
      onSaved(await unwrap(staffApi.sis.PUT('/fees/years/{yearId}/setup', { params: { path: { yearId: setup.year_id } }, body: { version, approve, options, items, grades, discount_types, plans, confirm_raise } })));
    } catch (e) {
      if (e instanceof ApiError && e.code === 'fees_raised_midyear') setRaising(true);
      else setError(e);
    } finally {
      setBusy(false);
    }
  };
  const approved = setup.status === 'approved';
  const status = approved ? (setup.issued_invoices > 0 ? 'issued' : 'approved') : setup.status;

  return (
    <Stack gap="lg">
      <PageHeader
        title={t('feeSetup.title', { year: isolate(setup.year_code) })}
        subtitle={t('feeSetup.subtitle')}
        actions={
          <>
            {picker}
            <Badge size="lg" radius="sm" variant="light" color={approved ? 'teal' : 'yellow'}>
              {t(`feeSetup.status.${status}`)}
            </Badge>
            {editable && !approved && (
              <Button variant="default" loading={busy} onClick={() => save(false)}>
                {t('feeSetup.saveDraft')}
              </Button>
            )}
            {editable && (
              <Button loading={busy} disabled={approved && !dirty} onClick={() => save(true)}>
                {t(approved ? 'feeSetup.save' : 'feeSetup.approve')}
              </Button>
            )}
          </>
        }
      />
      <ErrorAlert error={error} />
      <Modal opened={raising} onClose={() => setRaising(false)} title={t('feeSetup.raise.title')}>
        <Stack>
          <Text lh={1.8}>{t('feeSetup.raise.text')}</Text>
          <Group>
            <Button color="red" onClick={() => save(true, true)}>
              {t('feeSetup.raise.confirm')}
            </Button>
            <Button variant="default" data-autofocus onClick={() => setRaising(false)}>
              {t('action.cancel')}
            </Button>
          </Group>
        </Stack>
      </Modal>
      {justSaved && !dirty && (
        <Alert color="teal" variant="light" role="status">
          {t(approved ? 'feeSetup.savedApproved' : 'feeSetup.savedDraft')}
        </Alert>
      )}
      <Alert variant="light" color="blue">
        {t('feeSetup.note')}
      </Alert>

      <GradeAmounts draft={draft} change={change} editable={editable} fields={error instanceof ApiError ? error.fields : {}} />

      <Card>
        <CardTitle actions={editable && <EditDiscount setup={draft} onSave={(d) => change({ discount_types: [...draft.discount_types, d] })} />}>{t('feeSetup.discounts')}</CardTitle>
        <Table.ScrollContainer minWidth={640}>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('feeSetup.discount.type')}</Table.Th>
                <Table.Th>{t('feeSetup.discount.value')}</Table.Th>
                <Table.Th>{t('feeSetup.discount.appliesTo')}</Table.Th>
                <Table.Th>{t('feeSetup.discount.stackable')}</Table.Th>
                {editable && <Table.Th />}
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {draft.discount_types.map((d, i) => {
                const items = d.applies_to ?? draft.items.filter((x) => x.discountable).map((x) => x.code);
                return (
                  <Table.Tr key={d.code}>
                    <Table.Td fw={600}>{localized(d.name, locale)}</Table.Td>
                    <Table.Td>{d.value == null ? t('feeSetup.discount.byDecision') : d.calc === 'percent' ? `${money(d.value)}%` : t('money.sar', { amount: money(d.value) })}</Table.Td>
                    <Table.Td>
                      {draft.items
                        .filter((x) => items.includes(x.code))
                        .map((x) => localized(x.name, locale))
                        .join(t('list.separator'))}
                    </Table.Td>
                    <Table.Td>{t(d.stackable ? 'yes' : 'no')}</Table.Td>
                    {editable && (
                      <Table.Td>
                        <EditDiscount
                          setup={draft}
                          value={d}
                          onSave={(next) => change({ discount_types: draft.discount_types.map((x, j) => (j === i ? next : x)) })}
                          onRemove={() => change({ discount_types: draft.discount_types.filter((_, j) => j !== i) })}
                        />
                      </Table.Td>
                    )}
                  </Table.Tr>
                );
              })}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
        <Group px="lg" py="md" gap="sm" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
          <Text fz="sm" c="dimmed" maw={620}>
            {t('feeSetup.capNote')}
          </Text>
          <NumberInput aria-label={t('feeSetup.cap')} w={96} min={0} max={100} suffix="%" value={draft.options.discount_cap_percent} disabled={!editable} onChange={(v) => option({ discount_cap_percent: toNumber(v) ?? 0 })} />
        </Group>
      </Card>

      <Card>
        <CardTitle actions={editable && <EditPlan setup={draft} onSave={(p) => change({ plans: withPlan(draft.plans, p) })} />}>{t('feeSetup.plans')}</CardTitle>
        <SimpleGrid cols={{ base: 1, sm: 3 }} p="lg">
          {draft.plans.map((p) => (
            <Paper key={p.code} withBorder radius="md" p="md" style={{ borderColor: p.is_default ? tokens.color.primary : tokens.color.border }} data-testid={`plan-${p.code}`}>
              <Group justify="space-between" mb={6}>
                <Text fw={700}>{localized(p.name, locale)}</Text>
                {p.is_default && <Badge variant="light">{t('feeSetup.plan.default')}</Badge>}
              </Group>
              <Text fz="sm">
                {t('feeSetup.plan.count', { count: String(p.installments.length) })} · {isolate(shares(p).join(' / '))}
              </Text>
              <Text fz="sm" c="dimmed" mt={4}>
                {p.installments.length > 4
                  ? t('feeSetup.plan.range', { from: formatDate(p.installments[0]?.due_on, locale), to: formatDate(p.installments.at(-1)?.due_on, locale) })
                  : p.installments.map((x) => formatDate(x.due_on, locale)).join(' · ')}
              </Text>
              {editable && (
                <Group mt="sm">
                  <EditPlan
                    setup={draft}
                    value={p}
                    onSave={(next) => change({ plans: withPlan(draft.plans, next) })}
                    onRemove={p.is_default ? undefined : () => change({ plans: draft.plans.filter((x) => x.code !== p.code) })}
                  />
                </Group>
              )}
            </Paper>
          ))}
        </SimpleGrid>
        <Group px="lg" py="md" gap="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
          <NumberInput label={t('feeSetup.lead')} w={210} min={0} max={60} value={draft.options.invoice_lead_days} disabled={!editable} onChange={(v) => option({ invoice_lead_days: toNumber(v) ?? 0 })} />
          <Switch mt={24} label={t('feeSetup.auto')} checked={draft.options.auto_issue} disabled={!editable} onChange={(e) => option({ auto_issue: e.currentTarget.checked })} />
          <Text fz="sm" c="dimmed" w="100%">
            {t('feeSetup.leadNote')}
          </Text>
        </Group>
      </Card>

      <SimpleGrid cols={{ base: 1, sm: 2 }}>
        <Card>
          <CardTitle>{t('feeSetup.reminders')}</CardTitle>
          <Stack p="lg">
            <Group align="flex-end">
              <NumberInput label={t('feeSetup.reminderBefore')} w={160} min={1} max={60} value={draft.options.reminder_days_before ?? ''} disabled={!editable} onChange={(v) => option({ reminder_days_before: toNumber(v) })} />
              <NumberInput label={t('feeSetup.reminderAfter')} w={160} min={1} max={60} value={draft.options.reminder_days_after ?? ''} disabled={!editable} onChange={(v) => option({ reminder_days_after: toNumber(v) })} />
            </Group>
            <Switch label={t('feeSetup.reminderOn')} checked={draft.options.reminder_on_due_day} disabled={!editable} onChange={(e) => option({ reminder_on_due_day: e.currentTarget.checked })} />
            <Text fz="sm" c="dimmed">
              {t('feeSetup.reminderNote')}
            </Text>
          </Stack>
        </Card>
        <Card>
          <CardTitle>{t('feeSetup.withdrawal')}</CardTitle>
          <Radio.Group p="lg" aria-label={t('feeSetup.withdrawal')} value={draft.options.withdrawal_policy} onChange={(v) => option({ withdrawal_policy: v })}>
            <Stack>
              {(['cancel_unissued', 'prorate_credit'] as const).map((v) => (
                <Radio key={v} value={v} disabled={!editable} label={t(`feeSetup.withdrawal.${v}`)} description={t(`feeSetup.withdrawal.${v}.note`)} />
              ))}
            </Stack>
          </Radio.Group>
        </Card>
      </SimpleGrid>
    </Stack>
  );
}

/** نسب الأقساط، والمتساوية نسبة واحدة. */
const shares = (p: Plan) => {
  const all = p.installments.map((x) => `${x.percent}%`);
  return new Set(all).size === 1 ? all.slice(0, 1) : all;
};

/** خطة جديدة أو معدّلة، والافتراضية واحدة دائمًا. */
const withPlan = (plans: Plan[], next: Plan): Plan[] => {
  const list = plans.some((p) => p.code === next.code) ? plans.map((p) => (p.code === next.code ? next : p)) : [...plans, next];
  return next.is_default ? list.map((p) => ({ ...p, is_default: p.code === next.code })) : list;
};

/** مبلغ كل بند لكل صف. زر «للمرحلة» ينسخ مبالغ الصف إلى بقية مرحلته، فلا تُكتب الأرقام نفسها ست مرات. */
function GradeAmounts({ draft, change, editable, fields }: { draft: FeeSetup; change: (part: Partial<FeeSetup>) => void; editable: boolean; fields: Record<string, string[]> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const stage = (g: FeeSetup['grades'][number]) => localized(g.stage_name, locale);
  const amountOf = (g: FeeSetup['grades'][number], code: string) => g.amounts.find((a) => a.item_code === code)?.amount;
  const set = (gradeId: string, code: string, amount: number | null) =>
    change({
      grades: draft.grades.map((g) =>
        g.grade_id === gradeId ? { ...g, amounts: [...g.amounts.filter((a) => a.item_code !== code), ...(amount === null ? [] : [{ item_code: code, amount }])] } : g,
      ),
    });
  const copy = (from: FeeSetup['grades'][number]) => change({ grades: draft.grades.map((g) => (stage(g) === stage(from) ? { ...g, amounts: from.amounts } : g)) });
  const saveItem = (item: FeeItem) => change({ items: draft.items.some((i) => i.code === item.code) ? draft.items.map((i) => (i.code === item.code ? item : i)) : [...draft.items, item] });
  const removeItem = (code: string) =>
    change({
      items: draft.items.filter((i) => i.code !== code),
      grades: draft.grades.map((g) => ({ ...g, amounts: g.amounts.filter((a) => a.item_code !== code) })),
      discount_types: draft.discount_types.map((d) => ({ ...d, applies_to: d.applies_to?.filter((c) => c !== code) ?? null })),
    });

  return (
    <Card>
      <CardTitle actions={editable && <EditItem codes={draft.items.map((i) => i.code)} onSave={saveItem} />}>{t('feeSetup.amounts')}</CardTitle>
      <Table.ScrollContainer minWidth={760}>
        <Table verticalSpacing="xs" horizontalSpacing="md">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('staff.students.grade')}</Table.Th>
              {draft.items.map((item) => (
                <Table.Th key={item.code} style={{ verticalAlign: 'top' }}>
                  <Group gap={4} wrap="nowrap">
                    {localized(item.name, locale)}
                    {editable && <EditItem value={item} codes={[]} onSave={saveItem} onRemove={draft.items.length > 1 ? () => removeItem(item.code) : undefined} />}
                  </Group>
                  <Text fz="xs" c="dimmed" fw={400}>
                    {[item.discountable && t('feeSetup.item.discountable'), t(`feeSetup.tax.${item.tax_category}.short`), item.billing === 'first_installment' && t('feeSetup.item.first')].filter(Boolean).join(' · ')}
                  </Text>
                </Table.Th>
              ))}
              <Table.Th style={{ verticalAlign: 'top' }}>{t('money.total')}</Table.Th>
              {editable && <Table.Th />}
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {draft.grades.map((g, i) => (
              <Fragment key={g.grade_id}>
                {(i === 0 || stage(draft.grades[i - 1]!) !== stage(g)) && (
                  <Table.Tr style={{ background: tokens.color.surfaceMuted }}>
                    <Table.Td colSpan={draft.items.length + 3} fz="sm" fw={600} c="dimmed">
                      {stage(g)}
                    </Table.Td>
                  </Table.Tr>
                )}
                <Table.Tr>
                  <Table.Td fw={600}>{localized(g.grade_name, locale)}</Table.Td>
                  {draft.items.map((item) => (
                    <Table.Td key={item.code}>
                      {editable ? (
                        <NumberInput
                          aria-label={`${localized(g.grade_name, locale)} · ${stage(g)} · ${localized(item.name, locale)}`}
                          value={amountOf(g, item.code) ?? ''}
                          onChange={(v) => set(g.grade_id, item.code, toNumber(v))}
                          min={0}
                          max={1_000_000}
                          decimalScale={2}
                          thousandSeparator=","
                          hideControls
                          size="sm"
                          w={110}
                          error={!!fields[`grades[${i}].${item.code}`]}
                        />
                      ) : (
                        money(amountOf(g, item.code) ?? 0)
                      )}
                    </Table.Td>
                  ))}
                  <Table.Td fw={700}>{g.amounts.length > 0 ? money(g.amounts.reduce((sum, a) => sum + a.amount, 0)) : '—'}</Table.Td>
                  {editable && (
                    <Table.Td>
                      <Button variant="subtle" size="compact-sm" onClick={() => copy(g)} disabled={g.amounts.length === 0} aria-label={t('feeSetup.copyLabel', { grade: localized(g.grade_name, locale) })}>
                        {t('feeSetup.copy')}
                      </Button>
                    </Table.Td>
                  )}
                </Table.Tr>
              </Fragment>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
    </Card>
  );
}

interface EditProps<T> {
  value?: T;
  onSave: (value: T) => void;
  onRemove?: () => void;
}

/** نافذة التعديل: التغيير في المسودة على الشاشة، ولا يُحفظ إلا بزر الصفحة. */
function EditModal<T>({ value, blank, title, addLabel, ready, onSave, onRemove, children }: EditProps<T> & { blank: () => T; title: string; addLabel: string; ready: (v: T) => boolean; children: (v: T, set: (v: T) => void) => React.ReactNode }) {
  const { t } = useTranslation();
  const [draft, setDraft] = useState<T | null>(null);
  const close = () => setDraft(null);
  return (
    <>
      <Button variant={value ? 'subtle' : 'light'} size="compact-sm" onClick={() => setDraft(value ?? blank())} aria-label={value ? `${t('action.edit')}: ${title}` : undefined}>
        {value ? t('action.edit') : addLabel}
      </Button>
      <Modal opened={draft !== null} onClose={close} title={value ? title : addLabel} size="lg">
        {draft !== null && (
          <Stack>
            {children(draft, setDraft)}
            <Group justify="space-between">
              <Button
                disabled={!ready(draft)}
                onClick={() => {
                  onSave(draft);
                  close();
                }}
              >
                {t('feeSetup.apply')}
              </Button>
              {onRemove && (
                <Button
                  variant="subtle"
                  color="red"
                  onClick={() => {
                    onRemove();
                    close();
                  }}
                >
                  {t('action.remove')}
                </Button>
              )}
            </Group>
          </Stack>
        )}
      </Modal>
    </>
  );
}

function Names<T extends { name: { ar?: string | null; en?: string | null } }>({ value, set }: { value: T; set: (v: T) => void }) {
  const { t } = useTranslation();
  return (
    <SimpleGrid cols={2}>
      <TextInput label={t('feeSetup.nameAr')} dir="rtl" value={value.name.ar ?? ''} onChange={(e) => set({ ...value, name: { ...value.name, ar: e.currentTarget.value } })} />
      <TextInput label={t('feeSetup.nameEn')} dir="ltr" value={value.name.en ?? ''} onChange={(e) => set({ ...value, name: { ...value.name, en: e.currentTarget.value } })} />
    </SimpleGrid>
  );
}

function EditItem({ codes, ...props }: EditProps<FeeItem> & { codes: string[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <EditModal
      {...props}
      title={localized(props.value?.name, locale)}
      addLabel={t('feeSetup.item.add')}
      blank={() => ({ code: newCode('item', codes), name: { ar: '', en: '' }, discountable: false, tax_category: 'standard', billing: 'installments' })}
      ready={(v) => nameReady(v.name)}
    >
      {(v, set) => (
        <>
          <Names value={v} set={set} />
          <Radio.Group label={t('feeSetup.item.tax')} description={t('feeSetup.item.taxNote')} value={v.tax_category} onChange={(x) => set({ ...v, tax_category: x })}>
            <Stack gap="xs" mt="xs">
              <Radio value="education" label={t('feeSetup.tax.education')} />
              <Radio value="standard" label={t('feeSetup.tax.standard')} />
            </Stack>
          </Radio.Group>
          <Radio.Group label={t('feeSetup.item.billing')} value={v.billing} onChange={(x) => set({ ...v, billing: x })}>
            <Stack gap="xs" mt="xs">
              <Radio value="installments" label={t('feeSetup.billing.installments')} />
              <Radio value="first_installment" label={t('feeSetup.billing.first_installment')} />
            </Stack>
          </Radio.Group>
          <Checkbox label={t('feeSetup.item.discountable')} checked={v.discountable} onChange={(e) => set({ ...v, discountable: e.currentTarget.checked })} />
        </>
      )}
    </EditModal>
  );
}

function EditDiscount({ setup, ...props }: EditProps<DiscountType> & { setup: FeeSetup }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <EditModal
      {...props}
      title={localized(props.value?.name, locale)}
      addLabel={t('feeSetup.discount.add')}
      blank={() => ({ code: newCode('discount', setup.discount_types.map((d) => d.code)), name: { ar: '', en: '' }, kind: 'other', calc: 'percent', value: null, stackable: false, min_sibling_rank: null, max_sibling_rank: null, applies_to: null })}
      ready={(v) => nameReady(v.name) && (v.kind !== 'sibling' || (v.value != null && (v.min_sibling_rank ?? 0) >= 2)) && (v.value == null || (v.value > 0 && (v.calc !== 'percent' || v.value <= 100)))}
    >
      {(v, set) => (
        <>
          <Names value={v} set={set} />
          <Select
            label={t('feeSetup.discount.kind')}
            allowDeselect={false}
            data={['sibling', 'staff', 'merit', 'scholarship', 'other'].map((k) => ({ value: k, label: t(`feeSetup.kind.${k}`) }))}
            value={v.kind}
            onChange={(k) => k && set({ ...v, kind: k, min_sibling_rank: k === 'sibling' ? (v.min_sibling_rank ?? 2) : null, max_sibling_rank: k === 'sibling' ? v.max_sibling_rank : null })}
          />
          {v.kind === 'sibling' && (
            <Group>
              <NumberInput label={t('feeSetup.discount.fromRank')} w={180} min={2} max={20} value={v.min_sibling_rank ?? ''} onChange={(x) => set({ ...v, min_sibling_rank: toNumber(x) })} />
              <NumberInput label={t('feeSetup.discount.toRank')} w={180} min={v.min_sibling_rank ?? 2} max={20} value={v.max_sibling_rank ?? ''} onChange={(x) => set({ ...v, max_sibling_rank: toNumber(x) })} />
            </Group>
          )}
          <Group align="flex-end">
            <NumberInput label={t('feeSetup.discount.value')} description={v.kind === 'sibling' ? undefined : t('feeSetup.discount.valueNote')} min={0} max={v.calc === 'percent' ? 100 : 1_000_000} decimalScale={2} value={v.value ?? ''} onChange={(x) => set({ ...v, value: toNumber(x) })} />
            <SegmentedControl
              aria-label={t('feeSetup.discount.calc')}
              value={v.calc}
              onChange={(c) => set({ ...v, calc: c })}
              data={[
                { value: 'percent', label: t('feeSetup.calc.percent') },
                { value: 'amount', label: t('feeSetup.calc.amount') },
              ]}
            />
          </Group>
          <MultiSelect
            label={t('feeSetup.discount.appliesTo')}
            placeholder={(v.applies_to ?? []).length === 0 ? t('feeSetup.discount.allDiscountable') : undefined}
            data={setup.items.map((i) => ({ value: i.code, label: localized(i.name, locale) }))}
            value={v.applies_to ?? []}
            onChange={(x) => set({ ...v, applies_to: x.length > 0 ? x : null })}
          />
          <Checkbox label={t('feeSetup.discount.stackableLabel')} checked={v.stackable} onChange={(e) => set({ ...v, stackable: e.currentTarget.checked })} />
        </>
      )}
    </EditModal>
  );
}

function EditPlan({ setup, ...props }: EditProps<Plan> & { setup: FeeSetup }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const start = Number(setup.year_code.slice(0, 4)) || new Date().getFullYear();
  const total = (v: Plan) => Math.round(v.installments.reduce((s, x) => s + (x.percent || 0), 0) * 100) / 100;
  const ordered = (v: Plan) => v.installments.every((x, i) => !!x.due_on && (i === 0 || v.installments[i - 1]!.due_on < x.due_on));
  return (
    <EditModal
      {...props}
      title={localized(props.value?.name, locale)}
      addLabel={t('feeSetup.plan.add')}
      blank={() => ({ id: null, code: newCode('plan', setup.plans.map((p) => p.code)), name: { ar: '', en: '' }, is_default: false, installments: [{ seq: 1, due_on: `${start}-09-15`, percent: 100, issued: false }] })}
      ready={(v) => nameReady(v.name) && total(v) === 100 && ordered(v) && v.installments.every((x) => x.percent > 0)}
    >
      {(v, set) => {
        const update = (i: number, part: Partial<Plan['installments'][number]>) => set({ ...v, installments: v.installments.map((x, j) => (j === i ? { ...x, ...part } : x)) });
        return (
          <>
            <Names value={v} set={set} />
            {v.installments.map((x, i) => (
              <Group key={i} align="flex-end">
                <TextInput type="date" label={t('feeSetup.plan.due', { n: String(i + 1) })} value={x.due_on} disabled={x.issued} onChange={(e) => update(i, { due_on: e.currentTarget.value })} />
                <NumberInput label={t('feeSetup.plan.percent')} w={110} min={0} max={100} decimalScale={2} suffix="%" value={x.percent} disabled={x.issued} onChange={(p) => update(i, { percent: toNumber(p) ?? 0 })} />
                {x.issued ? (
                  <Text fz="sm" c="dimmed" pb={8}>
                    {t('feeSetup.plan.issued')}
                  </Text>
                ) : (
                  v.installments.length > 1 && (
                    <Button variant="subtle" color="gray" onClick={() => set({ ...v, installments: v.installments.filter((_, j) => j !== i).map((y, j) => ({ ...y, seq: j + 1 })) })}>
                      {t('action.remove')}
                    </Button>
                  )
                )}
              </Group>
            ))}
            <Group justify="space-between">
              <Button variant="light" size="compact-sm" disabled={v.installments.length >= 12} onClick={() => set({ ...v, installments: [...v.installments, { seq: v.installments.length + 1, due_on: '', percent: Math.max(0, 100 - total(v)), issued: false }] })}>
                {t('feeSetup.plan.addInstallment')}
              </Button>
              <Text fz="sm" c={total(v) === 100 ? 'dimmed' : 'red'}>
                {t('feeSetup.plan.sum', { sum: String(total(v)) })}
              </Text>
            </Group>
            <Checkbox label={t('feeSetup.plan.makeDefault')} checked={v.is_default} disabled={props.value?.is_default} onChange={(e) => set({ ...v, is_default: e.currentTarget.checked })} />
          </>
        );
      }}
    </EditModal>
  );
}
