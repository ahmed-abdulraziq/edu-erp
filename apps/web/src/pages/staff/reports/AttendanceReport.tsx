import { Anchor, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { money } from '../money';
import { Card, CardTitle, isolate } from '../ui';
import { useGrades } from './CollectionReport';
import { Choice, ExcelButton, Figure, Figures, Filters, Meter, percent, ReportTable } from './parts';

export function AttendanceReport() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [period, setPeriod] = useState<{ from?: string; to?: string }>({}); // فارغ: الفصل الجاري
  const [grade, setGrade] = useState('');
  const grades = useGrades();
  const query = { ...period, grade_id: grade || undefined };
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/reports/attendance', { params: { query } })), [period, grade]);
  return (
    <LoadState loaded={loaded}>
      {(r) => {
        const { totals } = r;
        const pick = (key: 'from' | 'to') => (value: string) => {
          if (!value) return;
          const next = { from: r.from, to: r.to, [key]: value };
          setPeriod(next.from > next.to ? { from: value, to: value } : next);
        };
        return (
          <>
            <div className="reports-head">
              <Filters>
                <TextInput type="date" dir="ltr" label={t('reports.attendance.from')} value={r.from} max={schoolToday()} onChange={(e) => pick('from')(e.currentTarget.value)} />
                <TextInput type="date" dir="ltr" label={t('reports.attendance.to')} value={r.to} max={schoolToday()} onChange={(e) => pick('to')(e.currentTarget.value)} />
                <Choice label={t('reports.grade')} value={grade} onChange={setGrade} options={grades} />
              </Filters>
              <ExcelButton name={`${t('reports.attendance')}-${r.from}-${r.to}`}
                load={() => unwrap(staffApi.sis.GET('/reports/attendance/excel', { params: { query: { ...query, from: r.from, to: r.to, locale } }, parseAs: 'blob' }))} />
            </div>
            <Figures>
              <Figure testId="report-attendance" label={t('reports.attendance.rate')} value={percent(totals.present + totals.late, totals.entries, 1)}
                note={t('reports.attendance.rateNote', { count: money(totals.entries) })} />
              <Figure label={t('reports.attendance.absence')} value={percent(totals.absent, totals.entries, 1)} note={t('reports.attendance.absenceNote', { count: money(totals.absent) })} />
              <Figure label={t('reports.attendance.late')} value={percent(totals.late, totals.entries, 1)} note={t('reports.attendance.lateNote', { count: money(totals.late) })} />
              <Figure label={t('reports.attendance.sheets')} value={money(totals.sheets)} note={t('reports.attendance.excusedNote', { count: money(totals.excused) })} />
            </Figures>
            <Card>
              <CardTitle>{t('reports.attendance.table')}</CardTitle>
              <ReportTable
                rows={r.rows}
                keyOf={(x) => x.grade_id!}
                empty={t('reports.empty')}
                columns={[
                  {
                    title: t('reports.grade'),
                    cell: (x) => (
                      <>
                        {localized(x.grade, locale)}
                        <Text fz="xs" c="dimmed">
                          {t('reports.studentsOf', { count: String(x.students) })}
                        </Text>
                      </>
                    ),
                    total: t('reports.total'),
                  },
                  { title: t('reports.attendance.days'), number: true, cell: (x) => money(x.entries), total: money(totals.entries) },
                  { title: t('reports.attendance.absent'), number: true, cell: (x) => `${money(x.absent)} · ${percent(x.absent, x.entries, 1)}`, total: `${money(totals.absent)} · ${percent(totals.absent, totals.entries, 1)}` },
                  { title: t('reports.attendance.lateColumn'), number: true, cell: (x) => `${money(x.late)} · ${percent(x.late, x.entries, 1)}`, total: `${money(totals.late)} · ${percent(totals.late, totals.entries, 1)}` },
                  { title: t('reports.attendance.excused'), number: true, cell: (x) => money(x.excused), total: money(totals.excused) },
                  { title: t('reports.attendance.rate'), width: 200, cell: (x) => <Meter part={x.present + x.late} whole={x.entries} />, total: percent(totals.present + totals.late, totals.entries) },
                ]}
              />
            </Card>
            <Card>
              <CardTitle>{t('reports.attendance.most', { count: String(r.absent_students) })}</CardTitle>
              <ReportTable
                rows={r.most_absent}
                keyOf={(x) => x.student_id}
                empty={t('reports.attendance.mostNone')}
                columns={[
                  {
                    title: t('reports.attendance.student'),
                    cell: (x) => (
                      <Anchor component={Link} to={`/students/${x.student_id}?tab=attendance`} fw={600}>
                        {localized(x.name, locale)}
                      </Anchor>
                    ),
                  },
                  { title: t('reports.grade'), cell: (x) => `${localized(x.grade, locale)}${x.section ? ` / ${isolate(x.section)}` : ''}` },
                  { title: t('reports.attendance.absent'), number: true, cell: (x) => t('reports.attendance.ofDays', { count: String(x.absent), total: String(x.recorded) }) },
                  { title: t('reports.attendance.absence'), number: true, cell: (x) => percent(x.absent, x.recorded, 1) },
                  { title: t('reports.attendance.lateColumn'), number: true, cell: (x) => x.late },
                  { title: t('reports.attendance.excused'), number: true, cell: (x) => x.excused },
                ]}
              />
            </Card>
            {r.absent_students > r.most_absent.length && (
              <Text fz="xs" c="dimmed">
                {t('reports.attendance.mostShown', { n: String(r.most_absent.length) })}
              </Text>
            )}
          </>
        );
      }}
    </LoadState>
  );
}
