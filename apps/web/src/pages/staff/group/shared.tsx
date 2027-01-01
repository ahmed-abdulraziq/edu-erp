import { Badge, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { money } from '../money';
import { ExcelButton, ReportTable, type Column } from '../reports/parts';
import { formatDate } from '../ui';

export type Dashboard = SisModel<'GroupDashboard'>;
export type SchoolDay = SisModel<'GroupSchoolDay'>;
type Stage = SisModel<'GroupStage'>;

/** «قبل 6 دقائق»: عمر ما وصل من المدرسة. */
export function ago(iso: string, locale: 'ar' | 'en'): string {
  const minutes = Math.max(0, Math.round((Date.now() - Date.parse(iso)) / 60_000));
  const format = new Intl.RelativeTimeFormat(`${locale}-u-nu-latn`, { numeric: 'auto' });
  if (minutes < 60) return format.format(-minutes, 'minute');
  if (minutes < 1440) return format.format(-Math.round(minutes / 60), 'hour');
  return format.format(-Math.round(minutes / 1440), 'day');
}

/** متى وصل رقم المدرسة، أو لماذا لا رقم لها. */
export function Freshness({ school }: { school: SchoolDay }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  if (school.state !== 'sending')
    return (
      <>
        <Badge variant="light" color={school.state === 'stopped' ? 'orange' : 'gray'} radius="sm" tt="none">
          {t(`group.state.${school.state}`)}
        </Badge>
        {school.taken_at && school.state === 'stopped' && (
          <Text fz="xs" c="dimmed">
            {formatDate(school.taken_at, locale)}
          </Text>
        )}
      </>
    );
  return (
    <Text span fz="sm" c="dimmed">
      {school.taken_at ? ago(school.taken_at, locale) : t('group.state.waiting')}
    </Text>
  );
}

export const groupExcel = (query: { day?: string; from?: string; to?: string }, locale: string) =>
  unwrap(staffApi.sis.GET('/group/reports/excel', { params: { query: { ...query, locale } }, parseAs: 'blob' })) as unknown as Promise<Blob>;

export function GroupExcel({ query, name }: { query: { day?: string; from?: string; to?: string }; name: string }) {
  const { locale } = useLocale();
  return <ExcelButton name={name} load={() => groupExcel(query, locale)} />;
}

/** المراحل صفوفًا والمدارس أعمدة، وآخرها المجموع. */
export function StagesTable({ data }: { data: Dashboard }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const columns = data.schools.filter((s) => s.figures);
  const of = (stage: Stage, id: string) => stage.schools.find((s) => s.school_id === id)?.enrolled ?? 0;
  const sum = (pick: (s: Stage) => number) => data.stages.reduce((n, s) => n + pick(s), 0);
  return (
    <ReportTable<Stage>
      rows={data.stages}
      keyOf={(s) => s.code}
      empty={t('group.empty.numbers')}
      minWidth={150 + (columns.length + 1) * 95}
      columns={[
        { title: t('group.stage'), cell: (s) => localized(s.name, locale), total: t('group.total') },
        ...columns.map((c): Column<Stage> => ({ title: localized(c.name, locale), number: true, cell: (s) => money(of(s, c.school_id)), total: money(sum((s) => of(s, c.school_id))) })),
        { title: t('reports.total'), number: true, cell: (s) => <b>{money(s.enrolled)}</b>, total: money(sum((s) => s.enrolled)) },
      ]}
    />
  );
}
