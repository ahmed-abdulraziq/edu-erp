import { SimpleGrid, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { money } from '../money';
import { Figure, Figures, Filters, Meter, percent, ReportTable } from '../reports/parts';
import '../reports/reports.css';
import { Card, CardTitle, formatDate, PageHeader } from '../ui';
import { SchoolsTable } from './GroupHome';
import { GroupExcel, StagesTable } from './shared';

type Installment = SisModel<'GroupInstallment'>;
type AttendanceRow = SisModel<'GroupAttendanceRow'>;

/** تقارير المجموعة: يوم بعينه كما كان (ولو غادرت مدرسة بعده)، والحضور في مدة. وملف Excel واحد بهما. */
export function GroupReports() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const today = schoolToday();
  const [day, setDay] = useState(''); // فارغ: الآن
  const [period, setPeriod] = useState({ from: `${today.slice(0, 8)}01`, to: today });
  const query = { day: day || undefined };
  const numbers = useLoad(() => unwrap(staffApi.sis.GET('/group/dashboard', { params: { query } })), [day]);
  const attendance = useLoad(() => unwrap(staffApi.sis.GET('/group/reports/attendance', { params: { query: period } })), [period]);
  const pick = (key: 'from' | 'to') => (value: string) => {
    if (!value) return;
    const next = { ...period, [key]: value };
    setPeriod(next.from > next.to ? { from: value, to: value } : next);
  };
  return (
    <>
      <PageHeader title={t('nav.reports')} subtitle={t('group.how')} actions={<GroupExcel query={{ ...query, ...period }} name={`${t('group.file')}-${day || today}`} />} />
      <Filters>
        <TextInput type="date" dir="ltr" label={t('group.day')} value={day || today} max={today} onChange={(e) => setDay(e.currentTarget.value === today ? '' : e.currentTarget.value)} />
      </Filters>
      <LoadState loaded={numbers}>
        {(data) => (
          <>
            <Card>
              <CardTitle>{t('nav.schools')}</CardTitle>
              <SchoolsTable data={data} />
            </Card>
            <SimpleGrid cols={{ base: 1, md: 2 }} spacing="lg" style={{ alignItems: 'start' }}>
              <Card>
                <CardTitle>{t('group.byStage')}</CardTitle>
                <StagesTable data={data} />
              </Card>
              <Card>
                <CardTitle>{t('group.byInstallment')}</CardTitle>
                <ReportTable<Installment>
                  rows={data.installments}
                  keyOf={(i) => String(i.seq)}
                  empty={t('group.empty.numbers')}
                  minWidth={520}
                  columns={[
                    {
                      title: t('reports.collection.installment'),
                      cell: (i) => (
                        <>
                          {t('invoices.installment', { n: String(i.seq) })}
                          <Text fz="xs" c="dimmed">
                            {i.first_due_on === i.last_due_on ? formatDate(i.first_due_on, locale) : t('sub.period', { from: formatDate(i.first_due_on, locale), to: formatDate(i.last_due_on, locale) })}
                          </Text>
                        </>
                      ),
                    },
                    { title: t('reports.collection.billed'), number: true, cell: (i) => money(i.billed) },
                    { title: t('reports.collection.collected'), number: true, cell: (i) => money(i.collected) },
                    { title: t('reports.collection.rate'), width: 150, cell: (i) => <Meter part={i.collected} whole={i.billed} /> },
                  ]}
                />
              </Card>
            </SimpleGrid>
          </>
        )}
      </LoadState>
      <div className="reports-head">
        <Text component="h2" fz="lg" fw={700}>
          {t('reports.attendance')}
        </Text>
        <Filters>
          <TextInput type="date" dir="ltr" label={t('reports.attendance.from')} value={period.from} max={today} onChange={(e) => pick('from')(e.currentTarget.value)} />
          <TextInput type="date" dir="ltr" label={t('reports.attendance.to')} value={period.to} max={today} onChange={(e) => pick('to')(e.currentTarget.value)} />
        </Filters>
      </div>
      <LoadState loaded={attendance}>
        {({ rows, totals }) => (
          <>
            <Figures>
              <Figure testId="group-rate" label={t('reports.attendance.rate')} value={percent(totals.present + totals.late, totals.entries, 1)} note={t('reports.attendance.rateNote', { count: money(totals.entries) })} />
              <Figure label={t('reports.attendance.absence')} value={percent(totals.absent, totals.entries, 1)} note={t('reports.attendance.absenceNote', { count: money(totals.absent) })} />
              <Figure label={t('reports.attendance.late')} value={percent(totals.late, totals.entries, 1)} note={t('reports.attendance.lateNote', { count: money(totals.late) })} />
              <Figure label={t('reports.attendance.sheets')} value={money(totals.sheets)} note={t('reports.attendance.excusedNote', { count: money(totals.excused) })} />
            </Figures>
            <Card>
              <ReportTable<AttendanceRow>
                rows={rows}
                keyOf={(r, i) => r.school_id ?? String(i)}
                empty={t('group.empty.numbers')}
                columns={[
                  { title: t('group.school'), cell: (r) => localized(r.name, locale), total: t('group.total') },
                  { title: t('reports.attendance.days'), number: true, cell: (r) => money(r.entries), total: money(totals.entries) },
                  { title: t('reports.attendance.absent'), number: true, cell: (r) => money(r.absent), total: money(totals.absent) },
                  { title: t('reports.attendance.lateColumn'), number: true, cell: (r) => money(r.late), total: money(totals.late) },
                  { title: t('reports.attendance.excused'), number: true, cell: (r) => money(r.excused), total: money(totals.excused) },
                  { title: t('reports.attendance.rate'), width: 200, cell: (r) => <Meter part={r.present + r.late} whole={r.entries} />, total: percent(totals.present + totals.late, totals.entries, 1) },
                ]}
              />
            </Card>
          </>
        )}
      </LoadState>
    </>
  );
}
