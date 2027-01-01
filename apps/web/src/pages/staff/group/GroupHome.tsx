import { Alert, Anchor, SimpleGrid, Text } from '@mantine/core';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { schoolToday } from '../attendance';
import { datesOf } from '../dates';
import { money } from '../money';
import { Figure, Figures, Meter, percent, ReportTable } from '../reports/parts';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, PageHeader } from '../ui';
import { Freshness, GroupExcel, StagesTable, type Dashboard, type SchoolDay } from './shared';

/** لوحة المجموعة: مجاميع ترسلها كل مدرسة، بلا اسم طالب. */
export function GroupHome() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const reads = useMe().permissions.includes('sis.group.read');
  const loaded = useLoad(() => (reads ? unwrap(staffApi.sis.GET('/group/dashboard')) : Promise.resolve(null)), [reads]);
  const { gregorian, hijri } = datesOf(new Date(`${schoolToday()}T00:00:00`), locale);
  return (
    <>
      <PageHeader title={t('nav.groupHome')} subtitle={t('attend.dates', { gregorian, hijri })} actions={loaded.data && loaded.data.schools.length > 0 && <GroupExcel query={{}} name={`${t('group.file')}-${schoolToday()}`} />} />
      <LoadState loaded={loaded}>
        {(data) =>
          !data ? null : data.schools.length === 0 ? (
            <Card p="lg">
              <Text c="dimmed">{t('group.empty.schools')}</Text>
            </Card>
          ) : (
            <Numbers data={data} />
          )
        }
      </LoadState>
    </>
  );
}

function Numbers({ data }: { data: Dashboard }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { students, attendance, fees, admission } = data.totals;
  // آخر قسط صدرت فواتيره في مدرسة واحدة على الأقل
  const current = data.installments.filter((i) => i.billed > 0).at(-1);
  const trials = data.schools.filter((s) => s.state === 'trial');
  const opened = data.schools.filter((s) => s.figures?.admission);
  return (
    <>
      <Figures>
        <Figure testId="group-students" label={t('group.students')} value={money(students.enrolled)} note={t('group.leftMonth', { count: String(students.left_this_month) })} />
        <Figure
          testId="group-attendance"
          label={t('group.today')}
          value={attendance ? percent(attendance.attended, attendance.students, 1) : '—'}
          note={attendance && (attendance.is_school_day ? t('group.todayNote', { absent: money(attendance.absent), done: String(attendance.recorded_sections), sections: String(attendance.sections) }) : t('group.noSchoolDay'))}
        />
        <Figure
          testId="group-collected"
          label={current ? t('group.collectedOf', { n: String(current.seq) }) : t('reports.collection.collected')}
          value={current ? percent(current.collected, current.billed) : '—'}
          note={current && t('group.collectedNote', { collected: money(current.collected), billed: money(current.billed) })}
        />
        <Figure testId="group-overdue" label={t('reports.collection.overdue')} value={fees ? t('money.sar', { amount: money(fees.overdue) }) : '—'} note={fees && t('group.overdueNote', { count: String(fees.overdue_guardians) })} />
      </Figures>
      {trials.length > 0 && (
        <Alert variant="light" color="blue">
          {t('group.trialNote', { schools: trials.map((s) => localized(s.name, locale)).join(t('list.separator')) })}
        </Alert>
      )}
      <Card>
        <CardTitle>{t('nav.schools')}</CardTitle>
        <Text fz="sm" c="dimmed" px="lg" pt="sm">
          {t('group.how')}
        </Text>
        <SchoolsTable data={data} />
      </Card>
      <SimpleGrid cols={{ base: 1, md: 2 }} spacing="lg" style={{ alignItems: 'start' }}>
        <Card>
          <CardTitle>{t('group.byStage')}</CardTitle>
          <StagesTable data={data} />
        </Card>
        {admission && (
          <Card>
            <CardTitle>{t('group.admission')}</CardTitle>
            <div style={{ padding: '4px 20px 16px' }}>
              <Line label={t('group.applications')} value={money(admission.applications)} />
              <Line label={t('group.accepted')} value={money(admission.accepted)} />
              <Line label={t('group.registered')} value={money(admission.registered)} />
              <Line label={t('group.waitlisted')} value={money(admission.waitlisted)} />
              <Line label={t('group.seatsLeft')} value={money(admission.seats_left)} />
              <Text fz="xs" c="dimmed" mt="sm">
                {t('group.admissionFrom', { schools: opened.map((s) => localized(s.name, locale)).join(t('list.separator')) })}
              </Text>
            </div>
          </Card>
        )}
      </SimpleGrid>
    </>
  );
}

function Line({ label, value }: { label: string; value: ReactNode }) {
  return (
    <div style={{ display: 'flex', justifyContent: 'space-between', gap: 12, padding: '10px 0', borderBottom: `1px solid ${tokens.color.divider}` }}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz="sm" fw={600}>
        {value}
      </Text>
    </div>
  );
}

export function SchoolsTable({ data }: { data: Dashboard }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { totals } = data;
  const seesSchools = useMe().permissions.includes('core.group.read');
  const show = <T,>(value: T | null | undefined, text: (v: T) => ReactNode) => (value == null ? '—' : text(value));
  return (
    <ReportTable<SchoolDay>
      rows={data.schools}
      keyOf={(s) => s.school_id}
      empty={t('group.empty.schools')}
      minWidth={900}
      columns={[
        {
          title: t('group.school'),
          cell: (s) =>
            seesSchools && s.state !== 'left' ? (
              <Anchor component={Link} to="/schools" fw={600}>
                {localized(s.name, locale)}
              </Anchor>
            ) : (
              localized(s.name, locale)
            ),
          total: t('group.total'),
        },
        { title: t('nav.students'), number: true, cell: (s) => show(s.figures, (f) => money(f.students.enrolled)), total: money(totals.students.enrolled) },
        {
          title: t(data.day ? 'group.thatDay' : 'group.today'),
          number: true,
          cell: (s) => show(s.figures?.attendance, (a) => percent(a.attended, a.students, 1)),
          total: show(totals.attendance, (a) => percent(a.attended, a.students, 1)),
        },
        { title: t('reports.collection.billed'), number: true, cell: (s) => show(s.figures?.fees, (f) => money(f.billed)), total: show(totals.fees, (f) => money(f.billed)) },
        { title: t('reports.collection.collected'), number: true, cell: (s) => show(s.figures?.fees, (f) => money(f.collected)), total: show(totals.fees, (f) => money(f.collected)) },
        { title: t('reports.collection.rate'), width: 170, cell: (s) => show(s.figures?.fees, (f) => <Meter part={f.collected} whole={f.billed} />), total: show(totals.fees, (f) => <Meter part={f.collected} whole={f.billed} />) },
        { title: t('reports.collection.overdue'), number: true, cell: (s) => show(s.figures?.fees, (f) => money(f.overdue)), total: show(totals.fees, (f) => money(f.overdue)) },
        { title: t(data.day ? 'group.stateColumn' : 'group.updated'), cell: (s) => (data.day && s.day && s.state !== 'left' ? formatDate(s.day, locale) : <Freshness school={s} />) },
      ]}
    />
  );
}
