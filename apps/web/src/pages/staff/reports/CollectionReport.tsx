import { Anchor, Pagination, SegmentedControl, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { money } from '../money';
import { Card, CardTitle, formatDate } from '../ui';
import { AsOf, Choice, ExcelButton, Figure, Figures, Filters, Meter, percent, ReportTable } from './parts';

type Row = SisModel<'CollectionRow'>;
const PAGE = 50;

export function CollectionReport() {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const arrears = params.get('view') === 'arrears';
  return (
    <>
      <div>
        <SegmentedControl
          value={arrears ? 'arrears' : 'grades'}
          onChange={(v) => setParams(v === 'arrears' ? { view: v } : {}, { replace: true })}
          data={[
            { value: 'grades', label: t('reports.collection.byGrade') },
            { value: 'arrears', label: t('reports.collection.arrears') },
          ]}
        />
      </div>
      {arrears ? <Arrears /> : <ByGrade />}
    </>
  );
}

/** صفوف المدرسة للاختيار؛ ومن لا يرى الهيكل الأكاديمي يرى التقرير بلا هذا الاختيار. */
export function useGrades() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const structure = useLoad(async () => {
    try {
      return await unwrap(staffApi.sis.GET('/academic/structure'));
    } catch (e) {
      if (e instanceof ApiError && e.status === 403) return null;
      throw e;
    }
  }, []);
  const grades = structure.data?.stages.flatMap((s) => s.grades) ?? [];
  return [{ value: '', label: t('reports.allGrades') }, ...grades.map((g) => ({ value: g.id, label: localized(g.name, locale) }))];
}

function ByGrade() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [installment, setInstallment] = useState('');
  const [grade, setGrade] = useState('');
  const [nationality, setNationality] = useState('');
  const grades = useGrades();
  const query = { installment: installment || undefined, grade_id: grade || undefined, nationality: nationality || undefined };
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/reports/collection', { params: { query } })), [installment, grade, nationality]);
  const which = (id: string) => (id === 'all' ? t('reports.collection.all') : id === 'final' ? t('reports.collection.final') : t('invoices.installment', { n: id }));

  return (
    <LoadState loaded={loaded}>
      {(r) => {
        const { totals } = r;
        const due = r.installments.find((i) => String(i.seq) === r.installment)?.due_on;
        return (
          <>
            <div className="reports-head">
              <Filters>
                <Choice label={t('reports.collection.installment')} value={r.installment} onChange={setInstallment}
                  options={[...r.installments.map((i) => String(i.seq)), 'all', 'final'].map((id) => ({ value: id, label: which(id) }))} />
                <Choice label={t('reports.grade')} value={grade} onChange={setGrade} options={grades} />
                <Choice label={t('reports.nationality')} value={nationality} onChange={setNationality}
                  options={['', 'SA', 'other'].map((v) => ({ value: v, label: t(`reports.nationality.${v || 'all'}`) }))} />
              </Filters>
              <ExcelButton name={`${t('reports.collection')}-${r.as_of}`}
                load={() => unwrap(staffApi.sis.GET('/reports/collection/excel', { params: { query: { ...query, installment: r.installment, locale } }, parseAs: 'blob' }))} />
            </div>
            <AsOf date={r.as_of} />
            <Figures>
              <Figure testId="report-billed" label={t('reports.collection.billed')} value={money(totals.billed)} note={t('reports.collection.invoices', { count: String(totals.invoices) })} />
              <Figure testId="report-collected" label={t('reports.collection.collected')} value={money(totals.collected)} note={t('reports.collection.rateNote', { rate: percent(totals.collected, totals.billed) })} />
              {totals.overdue > 0 ? (
                <Figure label={t('reports.collection.overdue')} value={money(totals.overdue)} note={t('reports.collection.guardians', { count: String(totals.overdue_guardians) })} />
              ) : (
                <Figure label={t('reports.collection.notDue')} value={money(totals.not_due)}
                  note={due && totals.not_due > 0 ? t('reports.collection.dueNote', { date: formatDate(due, locale) }) : t('reports.collection.sar')} />
              )}
              <Figure label={t('reports.collection.opening')} value={money(r.opening_arrears)} note={t('reports.collection.openingNote', { count: String(r.opening_guardians) })} />
            </Figures>
            <Card>
              <CardTitle>{t('reports.collection.table', { which: which(r.installment) })}</CardTitle>
              <ReportTable<Row>
                rows={r.rows}
                keyOf={(x) => x.grade_id}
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
                  { title: t('reports.collection.billed'), number: true, cell: (x) => money(x.billed), total: money(totals.billed) },
                  { title: t('reports.collection.collected'), number: true, cell: (x) => money(x.collected), total: money(totals.collected) },
                  { title: t('reports.collection.remaining'), number: true, cell: (x) => money(x.remaining), total: money(totals.remaining) },
                  { title: t('reports.collection.rate'), width: 220, cell: (x) => <Meter part={x.collected} whole={x.billed} />, total: percent(totals.collected, totals.billed) },
                ]}
              />
            </Card>
            <Text fz="xs" c="dimmed">
              {t('reports.collection.how')}
            </Text>
          </>
        );
      }}
    </LoadState>
  );
}

function Arrears() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [page, setPage] = useState(1);
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/reports/arrears', { params: { query: { page, page_size: PAGE } } })), [page]);
  return (
    <LoadState loaded={loaded}>
      {(r) => (
        <>
          <div className="reports-head">
            <AsOf date={r.as_of} />
            <ExcelButton name={`${t('reports.collection.arrears')}-${r.as_of}`} load={() => unwrap(staffApi.sis.GET('/reports/arrears/excel', { params: { query: { locale } }, parseAs: 'blob' }))} />
          </div>
          <Figures>
            <Figure testId="report-overdue" label={t('reports.arrears.total')} value={money(r.overdue)} note={t('reports.collection.guardians', { count: String(r.guardians) })} />
            <Figure label={t('reports.arrears.days30')} value={money(r.aging.days30)} note={t('reports.collection.sar')} />
            <Figure label={`${t('reports.arrears.days60')} · ${t('reports.arrears.days90')}`} value={money(r.aging.days60 + r.aging.days90)} note={t('reports.collection.sar')} />
            <Figure label={t('reports.arrears.older')} value={money(r.aging.older)} note={t('reports.collection.sar')} />
          </Figures>
          <Card>
            <ReportTable
              rows={r.rows}
              keyOf={(x) => x.guardian_id}
              empty={t('reports.arrears.none')}
              columns={[
                {
                  title: t('reports.arrears.guardian'),
                  cell: (x) => (
                    <>
                      {localized(x.guardian, locale)}
                      <Text fz="xs" c="dimmed">
                        {t('reports.arrears.count', { students: String(x.students), invoices: String(x.invoices) })}
                      </Text>
                    </>
                  ),
                },
                { title: t('reports.arrears.amount'), number: true, cell: (x) => <b>{money(x.overdue)}</b> },
                { title: t('reports.arrears.oldest'), cell: (x) => t('reports.arrears.daysLate', { date: formatDate(x.oldest_due_on, locale), days: String(x.days_late) }) },
                {
                  title: '',
                  cell: (x) => (
                    <Anchor component={Link} to={`/reports/statement?guardian=${x.guardian_id}`} fz="sm">
                      {t('reports.statement.link')}
                    </Anchor>
                  ),
                },
              ]}
            />
          </Card>
          {r.guardians > PAGE && <Pagination total={Math.ceil(r.guardians / PAGE)} value={page} onChange={setPage} mx="auto" />}
        </>
      )}
    </LoadState>
  );
}
