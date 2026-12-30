import { Alert, Anchor, Button, CopyButton, Group, Pagination, Progress, Select, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from '../ui';
import { ApplicationBadge, canProcess, canSetUp, schoolDay, when, type Row } from './shared';

const tabs = ['submitted', 'returned', 'meeting', 'waitlisted', 'accepted', 'closed'] as const;
const closed = ['registered', 'declined', 'withdrawn'];
const pageSize = 50;

/** طلبات القبول بحالاتها ومقاعد كل صف: ما يفتحه موظف القبول كل صباح. */
export function AdmissionsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [params, setParams] = useSearchParams();
  const tab = tabs.find((x) => x === params.get('tab')) ?? 'submitted';
  const year = params.get('year');
  const grade = params.get('grade');
  const campus = params.get('campus');
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 300);
  const [page, setPage] = useState(1);
  const loaded = useLoad(
    () => unwrap(staffApi.sis.GET('/admissions', { params: { query: { status: tab, academicYearId: year ?? undefined, gradeId: grade ?? undefined, campusId: campus ?? undefined, q: q || undefined, page } } })),
    [tab, year, grade, campus, q, page],
  );
  const set = (patch: Record<string, string | null>) => {
    const next = new URLSearchParams(params);
    for (const [k, v] of Object.entries(patch)) if (v) next.set(k, v);
    else next.delete(k);
    setPage(1);
    setParams(next, { replace: true });
  };

  return (
    <LoadState loaded={loaded}>
      {(data) => {
        const count = (status: string) => data.counts.filter((c) => (status === 'closed' ? closed.includes(c.status) : c.status === status)).reduce((sum, c) => sum + c.count, 0);
        const selected = data.years.find((y) => y.id === data.academic_year_id);
        const today = schoolDay(new Date());
        const period = !data.opens_on || !data.closes_on ? t('adm.noRound')
          : today < data.opens_on ? t('adm.opens', { date: formatDate(data.opens_on, locale) })
          : t(today > data.closes_on ? 'adm.closed' : 'adm.open', { date: formatDate(data.closes_on, locale) });
        const grades = [...new Map(data.seats.map((s) => [s.grade_id, localized(s.grade, locale)]))].map(([value, label]) => ({ value, label }));
        return (
          <>
            <PageHeader
              title={t('adm.title')}
              subtitle={selected && `${t('adm.year', { year: isolate(selected.code) })} · ${period}`}
              actions={
                <>
                  {data.years.length > 1 && (
                    <Select aria-label={t('apply.year')} data={data.years.map((y) => ({ value: y.id, label: y.code }))} value={data.academic_year_id} allowDeselect={false} onChange={(v) => set({ year: v, grade: null })} w={140} dir="ltr" />
                  )}
                  <Button component={Link} to="/admissions/deletions" variant="subtle">
                    {t('adm.deletions')}
                  </Button>
                  {data.page_url && (
                    <CopyButton value={data.page_url} timeout={3000}>
                      {({ copied, copy }) => (
                        <Button variant="default" onClick={copy}>
                          {t(copied ? 'adm.copied' : 'adm.copy')}
                        </Button>
                      )}
                    </CopyButton>
                  )}
                  {canSetUp(me) && (
                    <Button component={Link} to="/admissions/setup" variant="default">
                      {t('adm.setup')}
                    </Button>
                  )}
                </>
              }
            />
            {!data.page_url && (
              <Alert color="blue" variant="light" title={t('adm.notSetUp')}>
                {t('adm.notSetUpText')}
              </Alert>
            )}
            <Group gap="sm" role="group" aria-label={t('adm.tabs')}>
              {tabs.map((x) => (
                <Button key={x} variant={x === tab ? 'light' : 'default'} aria-pressed={x === tab} onClick={() => set({ tab: x === 'submitted' ? null : x })}
                  style={x === tab ? { border: `2px solid ${tokens.color.primary}` } : undefined}>
                  {t(`adm.tab.${x}`)} · {count(x)}
                </Button>
              ))}
            </Group>
            <Card>
              <CardTitle
                actions={
                  <Group gap="sm">
                    <TextInput aria-label={t('adm.search')} placeholder={t('adm.search')} value={text} onChange={(e) => (setText(e.currentTarget.value), setPage(1))} w={{ base: '100%', xs: 260 }} />
                    <Select aria-label={t('staff.students.grade')} placeholder={t('staff.students.allGrades')} data={grades} value={grade} onChange={(v) => set({ grade: v })} clearable w={180} />
                    {data.campuses.length > 1 && (
                      <Select aria-label={t('campus.label')} placeholder={t('campus.all')} data={data.campuses.map((c) => ({ value: c.id, label: localized(c.name, locale) }))} value={campus} onChange={(v) => set({ campus: v })} clearable w={150} />
                    )}
                  </Group>
                }
              >
                {t('adm.list')}
              </CardTitle>
              {data.items.length === 0 ? (
                <Text p="lg" c="dimmed">
                  {t('adm.none')}
                </Text>
              ) : (
                <Rows rows={data.items} processor={canProcess(me)} />
              )}
              {data.total > pageSize && (
                <Group justify="center" p="md">
                  <Pagination total={Math.ceil(data.total / pageSize)} value={page} onChange={setPage} />
                </Group>
              )}
            </Card>
            {data.seats.length > 0 && <Seats seats={data.seats} />}
          </>
        );
      }}
    </LoadState>
  );
}

function Rows({ rows, processor }: { rows: Row[]; processor: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const today = schoolDay(new Date());
  const remark = (r: Row) =>
    r.status === 'accepted' ? (r.confirmed ? (processor ? t('adm.readyToRegister') : '') : r.confirm_by && r.confirm_by < today ? t('adm.confirmLate') : t('adm.confirmBy', { date: formatDate(r.confirm_by, locale) }))
    : r.decline_reason ? t(`adm.reason.${r.decline_reason}`)
    : '';
  return (
    <Table.ScrollContainer minWidth={760}>
      <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="admissions">
        <Table.Thead>
          <Table.Tr>
            <Table.Th>{t('adm.student')}</Table.Th>
            <Table.Th>{t('adm.arrived')}</Table.Th>
            <Table.Th>{t('adm.status')}</Table.Th>
            <Table.Th>{t('adm.remark')}</Table.Th>
            <Table.Th />
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>
          {rows.map((r) => {
            const name = localized(r.student, locale);
            return (
              <Table.Tr key={r.id}>
                <Table.Td>
                  <Anchor component={Link} to={`/admissions/${r.id}`} fw={600}>
                    {name}
                  </Anchor>
                  <Text fz="sm" c="dimmed">
                    {localized(r.grade, locale)} · {t(`gender.${r.gender}`)} · {r.campus && `${localized(r.campus.name, locale)} · `}
                    <Ltr>{r.number}</Ltr>
                  </Text>
                </Table.Td>
                <Table.Td style={{ whiteSpace: 'nowrap' }}>{when(r.submitted_at, locale)}</Table.Td>
                <Table.Td>
                  <ApplicationBadge status={r.status} meeting={r.meeting_kind && r.meeting_at ? { kind: r.meeting_kind, at: r.meeting_at, status: r.meeting_status ?? '' } : null} position={r.waiting_position} confirmed={r.confirmed} />
                </Table.Td>
                <Table.Td>
                  {remark(r)}
                  {r.duplicate && (
                    <Text fz="sm" c={tokens.color.warning} fw={600}>
                      {t('adm.duplicate')}
                    </Text>
                  )}
                </Table.Td>
                <Table.Td style={{ textAlign: 'end' }}>
                  <Button component={Link} to={`/admissions/${r.id}`} variant="default" aria-label={t('adm.openLabel', { name })}>
                    {t('adm.openOne')}
                  </Button>
                </Table.Td>
              </Table.Tr>
            );
          })}
        </Table.Tbody>
      </Table>
    </Table.ScrollContainer>
  );
}

function Seats({ seats }: { seats: SisModel<'SeatPool'>[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card>
      <CardTitle>{t('adm.seats')}</CardTitle>
      <Text c="dimmed" px="lg" pt="md">
        {t('adm.seatsText')}
      </Text>
      <Table.ScrollContainer minWidth={640}>
        <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="seats">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('staff.students.grade')}</Table.Th>
              <Table.Th>{t('adm.taken')}</Table.Th>
              <Table.Th>{t('adm.pending')}</Table.Th>
              <Table.Th>{t('adm.waiting')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {seats.map((s) => (
              <Table.Tr key={`${s.grade_id}-${s.gender}-${s.campus?.id ?? ''}`}>
                <Table.Td>
                  <strong>{localized(s.grade, locale)}</strong> · {t(`gender.${s.gender}`)}
                  {s.campus && ` · ${localized(s.campus.name, locale)}`}
                </Table.Td>
                <Table.Td>
                  <Group gap="md" wrap="nowrap">
                    <Progress value={s.seats === 0 ? 100 : (s.taken / s.seats) * 100} color={s.free === 0 ? tokens.color.warning : 'brand'} flex={1} miw={120} aria-hidden />
                    <span style={{ whiteSpace: 'nowrap' }}>{t('adm.takenOf', { taken: String(s.taken), seats: String(s.seats) })}</span>
                  </Group>
                </Table.Td>
                <Table.Td>{s.pending}</Table.Td>
                <Table.Td>{s.waiting}</Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
    </Card>
  );
}
