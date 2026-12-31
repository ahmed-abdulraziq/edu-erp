import { Anchor, Badge, Button, Center, Group, NativeSelect, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { opsApi, staffApi, unwrap, type CoreModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { money, timeOf } from '../staff/money';
import { ExcelButton } from '../staff/reports/parts';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from '../staff/ui';

type Item = CoreModel<'AuditItem'>;
type Page = CoreModel<'AuditPage'>;
interface Filter {
  from: string;
  to: string;
  person: string;
  category: string;
  outcome: string;
  record: string;
  school: string;
}

const MaxRows = 50_000;
const riyadh = (date: Date) => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Riyadh' }).format(date);
const outcomeColor: Record<string, string> = { success: 'teal', denied: 'red', error: 'orange' };

/** ما لم يُختر لا يُرسل. وفريقنا والمجموعة اختياران في قائمة «من» نفسها. */
const queryOf = ({ person, school, ...f }: Filter) => ({
  from: f.from,
  to: f.to,
  category: f.category || undefined,
  outcome: f.outcome || undefined,
  record: f.record.trim() || undefined,
  school: school || undefined,
  ...(person === 'platform' || person === 'group' ? { by: person } : { person: person || undefined }),
});

const search = (app: 'staff' | 'ops', f: Filter, after?: string): Promise<Page> => {
  const { school, ...query } = queryOf(f);
  return app === 'ops'
    ? unwrap(opsApi.core.GET('/ops/audit', { params: { query: { ...query, school, after } } }))
    : unwrap(staffApi.core.GET('/audit', { params: { query: { ...query, after } } }));
};

const file = (app: 'staff' | 'ops', f: Filter, locale: 'ar' | 'en'): Promise<Blob> => {
  const { school, ...query } = queryOf(f);
  return app === 'ops'
    ? (unwrap(opsApi.core.GET('/ops/audit/export', { params: { query: { ...query, school, locale } }, parseAs: 'blob' })) as Promise<Blob>)
    : (unwrap(staffApi.core.GET('/audit/export', { params: { query: { ...query, locale } }, parseAs: 'blob' })) as Promise<Blob>);
};

/** من فعل ماذا، ومتى. للمدرسة سجلها، ولفريقنا سجل المدارس كلها. */
export function AuditPage({ app }: { app: 'staff' | 'ops' }) {
  const { t } = useTranslation();
  const [params] = useSearchParams();
  const record = params.get('record') ?? '';
  const first: Filter = {
    from: riyadh(new Date(Date.now() - (record ? 365 : 6) * 86_400_000)), to: riyadh(new Date()), person: '', category: '', outcome: '', record, school: params.get('school') ?? '',
  };
  // عدّاد مع البحث: الضغطة الثانية بالبحث نفسه تجيء بما سُجّل بعد الأولى
  const [asked, setAsked] = useState({ filter: first, times: 0 });
  return (
    <>
      <PageHeader title={t('audit.title')} subtitle={t('audit.subtitle')} />
      <Search app={app} first={first} onSearch={(filter) => setAsked((old) => ({ filter, times: old.times + 1 }))} />
      <Results key={asked.times} app={app} filter={asked.filter} />
    </>
  );
}

function Search({ app, first, onSearch }: { app: 'staff' | 'ops'; first: Filter; onSearch: (filter: Filter) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [v, setV] = useState(first);
  const set = (key: keyof Filter) => (e: { currentTarget: { value: string } }) => {
    const { value } = e.currentTarget;
    setV((old) => ({ ...old, [key]: value }));
  };
  const people = useLoad(async () => (app === 'staff' ? unwrap(staffApi.core.GET('/staff')) : []), [app]);
  const schools = useLoad(async () => (app === 'ops' ? unwrap(opsApi.core.GET('/ops/schools')) : []), [app]);
  const submit = (e: FormEvent) => {
    e.preventDefault();
    onSearch(v);
  };
  return (
    <Card p="lg">
      <form onSubmit={submit}>
        <SimpleGrid cols={{ base: 1, xs: 2, md: 3 }} spacing="md">
          <TextInput type="date" dir="ltr" label={t('audit.from')} value={v.from} max={v.to} onChange={set('from')} required />
          <TextInput type="date" dir="ltr" label={t('audit.to')} value={v.to} min={v.from} onChange={set('to')} required />
          {app === 'ops' && (
            <NativeSelect
              label={t('audit.school')}
              value={v.school}
              onChange={set('school')}
              data={[{ value: '', label: t('audit.allSchools') }, ...(schools.data ?? []).map((s) => ({ value: s.tenant_id, label: localized(s.name, locale) }))]}
            />
          )}
          <NativeSelect
            label={t('audit.who')}
            value={v.person}
            onChange={set('person')}
            data={[
              { value: '', label: t('audit.everyone') },
              { value: 'platform', label: t('audit.platform') },
              { value: 'group', label: t('audit.group') },
              ...(people.data ?? []).map((p) => ({ value: p.person_id, label: localized(p.display_name, locale) })),
            ]}
          />
          <NativeSelect
            label={t('audit.kind')}
            value={v.category}
            onChange={set('category')}
            data={[{ value: '', label: t('audit.allKinds') }, ...['data_access', 'admin', 'billing', 'security'].map((c) => ({ value: c, label: t(`audit.category.${c}`) }))]}
          />
          <NativeSelect
            label={t('audit.outcome')}
            value={v.outcome}
            onChange={set('outcome')}
            data={[{ value: '', label: t('audit.allOutcomes') }, ...['success', 'denied', 'error'].map((c) => ({ value: c, label: t(`audit.outcomeOf.${c}`) }))]}
          />
          <TextInput label={t('audit.record')} placeholder={t('audit.recordHint')} value={v.record} maxLength={60} onChange={set('record')} />
        </SimpleGrid>
        <Button type="submit" mt="md">
          {t('audit.search')}
        </Button>
      </form>
    </Card>
  );
}

function Results({ app, filter }: { app: 'staff' | 'ops'; filter: Filter }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => search(app, filter), [app, filter]);
  const [more, setMore] = useState<Page[]>([]);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  return (
    <LoadState loaded={loaded}>
      {(page) => {
        const items = [page, ...more].flatMap((p) => p.items);
        const { next } = more.at(-1) ?? page;
        const total = page.total ?? 0;
        const older = async () => {
          setBusy(true);
          setError(undefined);
          try {
            const p = await search(app, filter, next!);
            setMore((list) => [...list, p]);
          } catch (e) {
            setError(e);
          } finally {
            setBusy(false);
          }
        };
        return (
          <Card>
            <CardTitle actions={total > 0 && total <= MaxRows && <ExcelButton name={`${t('audit.title')}-${filter.from}-${filter.to}`} load={() => file(app, filter, locale)} />}>
              <span data-testid="audit-total">{total > MaxRows ? t('audit.tooMany', { count: money(MaxRows) }) : t('audit.rows', { count: money(total) })}</span>
            </CardTitle>
            {total > MaxRows && (
              <Text fz="sm" c="dimmed" px="lg" pt="sm">
                {t('audit.narrow')}
              </Text>
            )}
            {items.length === 0 ? (
              <Text c="dimmed" p="lg">
                {t('audit.none')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={app === 'ops' ? 980 : 820}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead bg={tokens.color.surfaceMuted}>
                    <Table.Tr>
                      <Table.Th>{t('audit.time')}</Table.Th>
                      {app === 'ops' && <Table.Th>{t('audit.school')}</Table.Th>}
                      <Table.Th>{t('audit.who')}</Table.Th>
                      <Table.Th>{t('audit.what')}</Table.Th>
                      <Table.Th>{t('audit.on')}</Table.Th>
                      <Table.Th>{t('audit.outcome')}</Table.Th>
                      <Table.Th>{t('devices.address')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {items.map((i) => (
                      <Table.Tr key={i.id}>
                        <Table.Td>
                          {formatDate(i.occurred_at, locale)} {isolate(timeOf(i.occurred_at))}
                        </Table.Td>
                        {app === 'ops' && <Table.Td>{localized(i.school, locale) || '—'}</Table.Td>}
                        <Table.Td>
                          <Who item={i} />
                        </Table.Td>
                        <Table.Td>{localized(i.action_name, locale)}</Table.Td>
                        <Table.Td>
                          <On item={i} linked={app === 'staff'} />
                        </Table.Td>
                        <Table.Td>
                          <Badge variant="light" radius="sm" tt="none" color={outcomeColor[i.outcome] ?? 'gray'}>
                            {t(`audit.outcomeOf.${i.outcome}`, { defaultValue: i.outcome })}
                          </Badge>
                        </Table.Td>
                        <Table.Td>{i.ip_address ? <Ltr>{i.ip_address}</Ltr> : '—'}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )}
            {(next || !!error) && (
              <Center p="md">
                <Stack gap="sm">
                  <ErrorAlert error={error} />
                  {next && (
                    <Button variant="default" loading={busy} onClick={older}>
                      {t('audit.older')}
                    </Button>
                  )}
                </Stack>
              </Center>
            )}
          </Card>
        );
      }}
    </LoadState>
  );
}

function Who({ item: { actor } }: { item: Item }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const kind = t(`audit.actor.${actor.kind}`, { defaultValue: '' });
  const name = localized(actor.name, locale);
  return (
    <>
      <Text fz="sm">{name || kind || '—'}</Text>
      <Text fz="xs" c="dimmed">
        {[name && kind, localized(actor.organization, locale)].filter(Boolean).join(' · ')}
      </Text>
    </>
  );
}

/** الطالب والفاتورة يُفتحان من السطر. وما لا رقم له يُذكر نوعه وحده. */
function On({ item: { resource }, linked }: { item: Item; linked: boolean }) {
  const { locale } = useLocale();
  if (!resource) return '—';
  const label = localized(resource.label, locale);
  const text = (
    <Group gap={4} component="span" wrap="nowrap">
      {localized(resource.name, locale)} {label && isolate(label)}
    </Group>
  );
  const to = resource.id && ({ student: '/students/', 'student.student': '/students/', invoice: '/invoices/' } as Record<string, string>)[resource.type];
  return linked && to && label ? (
    <Anchor component={Link} to={`${to}${resource.id}`} fz="sm">
      {text}
    </Anchor>
  ) : (
    text
  );
}
