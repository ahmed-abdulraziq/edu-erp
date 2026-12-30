import { Alert, Badge, Button, Group, Paper, SegmentedControl, SimpleGrid, Stack, Table, Text, TextInput, Tooltip } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { errorText, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { AbsenceLimits } from './AbsenceLimits';
import { schoolToday, statuses, statusColor, useStatusText } from './attendance';
import { datesOf } from './dates';
import { RemindButton } from './LateSections';
import { timeOf } from './money';
import { can, useMe } from './StaffShell';
import { Card, isolate, PageHeader } from './ui';

type Day = SisModel<'AttendanceDay'>;
type Section = SisModel<'SectionDay'>;

export const loadDay = (date?: string) => unwrap(staffApi.sis.GET('/attendance/sections', { params: { query: { date } } }));

export function useSectionTitle() {
  const { locale } = useLocale();
  return (s: Section) => `${localized(s.grade, locale)} / ${isolate(s.code)}`;
}

const sheetLink = (s: Section, date: string) => `/attendance/${s.section_id}${date === schoolToday() ? '' : `?date=${date}`}`;

/** حضور المدرسة في يوم: ما سُجّل من الشعب وما لم يُسجَّل، لمن يرى المدرسة كلها. */
export function AttendancePage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [params, setParams] = useSearchParams();
  const date = params.get('date') ?? schoolToday();
  const limits = params.get('tab') === 'limits';
  const missing = params.get('show') === 'missing';
  const me = useMe();
  const loaded = useLoad(() => loadDay(date), [date]);
  const set = (key: string, value: string | null) => {
    const next = new URLSearchParams(params);
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next, { replace: true });
  };
  const { gregorian, hijri } = datesOf(new Date(`${date}T00:00:00`), locale);

  return (
    <>
      <PageHeader
        title={t('attend.title')}
        subtitle={t('attend.dates', { gregorian, hijri })}
        actions={!limits &&
          <>
            {can(me, 'sis.attendance', 'sis.academic.manage') && loaded.data && <RecordBy value={loaded.data.record_by} onSaved={loaded.reload} />}
            <TextInput type="date" dir="ltr" aria-label={t('attend.date')} value={date} max={schoolToday()} onChange={(e) => e.currentTarget.value && set('date', e.currentTarget.value)} />
          </>
        }
      />
      <Group>
        <SegmentedControl
          value={limits ? 'limits' : 'day'}
          onChange={(v) => set('tab', v === 'limits' ? v : null)}
          data={[
            { value: 'day', label: t('attend.tab.day') },
            { value: 'limits', label: t('attend.tab.limits') },
          ]}
        />
      </Group>
      {limits ? <AbsenceLimits /> : <LoadState loaded={loaded}>
        {(day) => {
          const recorded = day.sections.filter((s) => s.recorded);
          // يوم بلا دوام: لا شعبة متأخرة فيه، ولا يظهر إلا ما سُجّل قبل أن يصير إجازة
          if (!day.is_school_day)
            return (
              <>
                <DayNote day={day} />
                {recorded.length > 0 && (
                  <Card>
                    <SectionsTable sections={recorded} date={date} />
                  </Card>
                )}
              </>
            );
          const unrecorded = day.sections.filter((s) => !s.recorded);
          const shown = missing ? unrecorded : day.sections;
          return (
            <>
              <DayNote day={day} />
              <Totals day={day} />
              <Card>
                <Group p="md" justify="space-between" align="flex-start">
                  <SegmentedControl
                    value={missing ? 'missing' : 'all'}
                    onChange={(v) => set('show', v === 'missing' ? 'missing' : null)}
                    data={[
                      { value: 'all', label: t('attend.filter.all') },
                      { value: 'missing', label: t('attend.filter.missing', { count: String(unrecorded.length) }) },
                    ]}
                  />
                  {missing && !me.viewed && unrecorded.length > 0 && date === day.today && <RemindButton onReminded={loaded.reload} />}
                </Group>
                {shown.length === 0 ? (
                  <Text c="dimmed" ta="center" p="lg">
                    {t('attend.noneSchool')}
                  </Text>
                ) : (
                  <SectionsTable sections={shown} date={date} />
                )}
              </Card>
            </>
          );
        }}
      </LoadState>}
    </>
  );
}

/** موعد التسجيل: يُحفظ حين يترك الحقل، فلا زر لإعداد واحد. */
function RecordBy({ value, onSaved }: { value: string; onSaved: () => void }) {
  const { t } = useTranslation();
  const [error, setError] = useState<unknown>();
  const save = async (time: string) => {
    if (!time || time === value.slice(0, 5)) return;
    setError(undefined);
    try {
      const now = await unwrap(staffApi.sis.GET('/attendance/settings'));
      await unwrap(staffApi.sis.PUT('/attendance/settings', { body: { ...now, record_by: `${time}:00` } }));
      onSaved();
    } catch (e) {
      setError(e);
    }
  };
  return (
    <Tooltip label={t('attend.recordByNote')} multiline w={260}>
      <TextInput type="time" dir="ltr" key={value} label={t('attend.recordBy')} defaultValue={value.slice(0, 5)} min="05:00" max="18:00" error={error ? errorText(error) : undefined} onBlur={(e) => save(e.currentTarget.value)} />
    </Tooltip>
  );
}

function DayNote({ day }: { day: Day }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  if (day.in_year && day.is_school_day) return null;
  return (
    <Alert color="yellow" variant="light">
      {day.holiday ? t('attend.holiday', { name: localized(day.holiday, locale) }) : t(day.in_year ? 'attend.notSchoolDay' : 'attend.outsideYear')}
    </Alert>
  );
}

function Totals({ day }: { day: Day }) {
  const { t } = useTranslation();
  const { totals } = day;
  const stat = (label: string, value: string) => (
    <Paper withBorder radius="lg" p="md" style={{ borderColor: tokens.color.border }}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz={tokens.font.size.h1} fw={700} mt={2}>
        {value}
      </Text>
    </Paper>
  );
  return (
    <SimpleGrid cols={{ base: 2, md: 4 }} spacing="md" data-testid="attendance-totals">
      {stat(t('attend.rate'), rateOf(totals))}
      {stat(t('attend.sectionsRecorded'), t('attend.ofTotal', { n: String(totals.recorded_sections), total: String(totals.sections) }))}
      {stat(t('attend.absentees'), String(totals.absent))}
      {stat(t('attend.lateOnes'), String(totals.late))}
    </SimpleGrid>
  );
}

/** الحاضرون والمتأخرون من طلاب الشعب المسجَّلة وحدها. */
export const rateOf = (totals: Day['totals']) => (totals.students === 0 ? '—' : isolate(`${((totals.attended / totals.students) * 100).toFixed(1)}%`));

function SectionsTable({ sections, date }: { sections: Section[]; date: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const title = useSectionTitle();
  return (
    <Table.ScrollContainer minWidth={680}>
      <Table verticalSpacing="sm" horizontalSpacing="lg">
        <Table.Thead>
          <Table.Tr>
            <Table.Th>{t('attend.section')}</Table.Th>
            <Table.Th>{t('attend.teacher')}</Table.Th>
            <Table.Th>{t('attend.state')}</Table.Th>
            <Table.Th />
            <Table.Th />
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>
          {sections.map((s) => (
            <Table.Tr key={s.section_id}>
              <Table.Td fw={600}>{title(s)}</Table.Td>
              <Table.Td>{s.homeroom ? localized(s.homeroom.name, locale) : <Text span fz="sm" c="dimmed">{t('attend.noHomeroom')}</Text>}</Table.Td>
              <Table.Td>
                <RecordedBadge section={s} />
              </Table.Td>
              <Table.Td>{s.recorded ? <Counts section={s} /> : <Text fz="sm" c="dimmed">{t('attend.students', { count: String(s.students) })}</Text>}</Table.Td>
              <Table.Td ta="end">
                <Button component={Link} to={sheetLink(s, date)} size="xs" variant={s.recorded || !s.can_record ? 'default' : 'light'}>
                  {t(!s.can_record ? 'attend.view' : s.recorded ? 'attend.open' : 'attend.record')}
                </Button>
              </Table.Td>
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
    </Table.ScrollContainer>
  );
}

function RecordedBadge({ section }: { section: Section }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={section.recorded ? 'teal' : 'gray'}>
      {section.recorded ? t('attend.recordedAt', { time: isolate(timeOf(section.recorded_at!)) }) : t('attend.waiting')}
    </Badge>
  );
}

function Counts({ section }: { section: Section }) {
  const text = useStatusText();
  const { t } = useTranslation();
  return (
    <Group gap={6}>
      {statuses.map((status) => {
        const count = section[status];
        return status !== 'present' && count === 0 ? null : (
          <Text key={status} span fz="xs" fw={600} px={8} py={3} style={{ borderRadius: tokens.radius.sm, background: statusColor[status].bg, color: statusColor[status].fg, whiteSpace: 'nowrap' }}>
            {t('attend.countOf', { label: text(status, section.gender === 'girls'), count: String(count) })}
          </Text>
        );
      })}
    </Group>
  );
}

/** صفحة المعلم الرئيسية: شعبه اليوم، والتي عليه تسجيلها أولًا. للجوال قبل غيره. */
export function TeacherSections() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const title = useSectionTitle();
  const loaded = useLoad(() => loadDay(), []);
  return (
    <LoadState loaded={loaded}>
      {(day) => {
        const sections = [...day.sections].sort((a, b) => Number(b.can_record && !b.recorded) - Number(a.can_record && !a.recorded));
        return (
          <Stack gap="md" component="section" aria-label={t('attend.mine')}>
            <Text component="h2" fz={tokens.font.size.h3} fw={700} m={0}>
              {t('attend.mine')}
            </Text>
            <DayNote day={day} />
            {sections.length === 0 && (
              <Card p="lg">
                <Text c="dimmed">{t('attend.none')}</Text>
              </Card>
            )}
            <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="md">
              {sections.map((s) => (
                <Card key={s.section_id} p="md" aria-label={title(s)}>
                  <Stack gap="sm">
                    <Group justify="space-between" wrap="nowrap" align="flex-start">
                      <div style={{ minWidth: 0 }}>
                        <Text fw={700} fz={tokens.font.size.h3}>
                          {title(s)}
                        </Text>
                        <Text fz="sm" c="dimmed">
                          {t(s.gender === 'girls' ? 'attend.studentsGirls' : 'attend.students', { count: String(s.students) })}
                          {!s.can_record && s.homeroom && ` · ${t('attend.homeroom', { name: localized(s.homeroom.name, locale) })}`}
                        </Text>
                      </div>
                      {(s.recorded || day.is_school_day) && <RecordedBadge section={s} />}
                    </Group>
                    {s.recorded && <Counts section={s} />}
                    {(s.recorded || day.is_school_day) && (
                      <Button component={Link} to={sheetLink(s, day.date)} size="md" fullWidth variant={s.can_record && !s.recorded ? 'filled' : 'default'} disabled={s.students === 0}>
                        {t(!s.can_record ? 'attend.view' : s.recorded ? 'attend.open' : 'attend.record')}
                      </Button>
                    )}
                  </Stack>
                </Card>
              ))}
            </SimpleGrid>
          </Stack>
        );
      }}
    </LoadState>
  );
}

