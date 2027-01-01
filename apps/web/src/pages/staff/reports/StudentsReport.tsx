import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { money } from '../money';
import { Card, CardTitle, isolate } from '../ui';
import { AsOf, ExcelButton, Figure, Figures, percent, ReportTable, type Column } from './parts';

type Row = SisModel<'HeadcountRow'>;

export function StudentsReport() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/reports/students')), []);
  return (
    <LoadState loaded={loaded}>
      {(r) => {
        const { totals } = r;
        const count = (title: string, pick: (x: Row) => number): Column<Row> => ({ title, number: true, cell: (x) => money(pick(x)), total: money(pick(totals)) });
        return (
          <>
            <div className="reports-head">
              <AsOf date={r.as_of} />
              <ExcelButton name={`${t('reports.students')}-${r.as_of}`} load={() => unwrap(staffApi.sis.GET('/reports/students/excel', { params: { query: { locale } }, parseAs: 'blob' }))} />
            </div>
            <Figures>
              <Figure testId="report-enrolled" label={t('reports.students.enrolled')} value={money(totals.enrolled)}
                note={`${t('reports.students.boys')} ${money(totals.male)} · ${t('reports.students.girls')} ${money(totals.female)}`} />
              <Figure label={t('reports.students.saudi')} value={percent(totals.saudi, totals.enrolled)}
                note={`${t('reports.students.saudi')} ${money(totals.saudi)} · ${t('reports.students.other')} ${money(totals.other)}`} />
              <Figure label={t('reports.students.seats')} value={totals.capacity === null ? '—' : money(totals.capacity)}
                note={totals.capacity ? t('reports.students.seatsNote', { rate: percent(totals.enrolled - totals.unplaced, totals.capacity) }) : undefined} />
              <Figure label={t('reports.students.left')} value={money(totals.withdrawn + totals.transferred)}
                note={t('reports.students.leftNote', { withdrawn: String(totals.withdrawn), transferred: String(totals.transferred) })} />
            </Figures>
            <Card>
              <CardTitle>{t('reports.students.table', { year: isolate(r.year ?? '') })}</CardTitle>
              <ReportTable<Row>
                rows={r.rows}
                keyOf={(x) => x.grade_id!}
                empty={t('reports.empty')}
                minWidth={820}
                columns={[
                  { title: t('reports.grade'), cell: (x) => localized(x.grade, locale), total: t('reports.total') },
                  count(t('reports.students.sections'), (x) => x.sections),
                  count(t('reports.students.enrolled'), (x) => x.enrolled),
                  count(t('reports.students.boys'), (x) => x.male),
                  count(t('reports.students.girls'), (x) => x.female),
                  count(t('reports.students.saudi'), (x) => x.saudi),
                  count(t('reports.students.other'), (x) => x.other),
                  count(t('reports.students.unplaced'), (x) => x.unplaced),
                  count(t('reports.students.left'), (x) => x.withdrawn + x.transferred),
                ]}
              />
            </Card>
          </>
        );
      }}
    </LoadState>
  );
}
