import { Alert, Button, Group, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { useSectionTitle } from './AttendancePage';
import { timeOf } from './money';
import { Card, CardTitle, isolate } from './ui';

type Day = SisModel<'AttendanceDay'>;
type Section = SisModel<'SectionDay'>;
const SHOWN = 6;

const late = (day: Day) => day.sections.filter((s) => !s.recorded && s.students > 0).sort((a, b) => (b.minutes_late ?? 0) - (a.minutes_late ?? 0));

/** شعب لم تسجّل اليوم، وزر يذكّر معلميها. تُعرض في يوم الدراسة وحده. */
export function LateSectionsCard({ day, onReminded }: { day: Day; onReminded: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const title = useSectionTitle();
  const sections = late(day);
  if (!day.is_school_day) return null;
  const lateness = (s: Section) => {
    if (s.minutes_late === null) return t('home.notDueYet', { time: isolate(day.record_by.slice(0, 5)) });
    return s.minutes_late < 60 ? t('home.minutesLate', { minutes: String(s.minutes_late) }) : t('home.hoursLate', { hours: (s.minutes_late / 60).toFixed(1).replace('.0', '') });
  };
  return (
    <Card aria-label={t('home.lateSections')} role="region">
      <CardTitle>{t('home.lateSections')}</CardTitle>
      <Stack gap="sm" p="lg">
        {sections.length === 0 && <Text c="dimmed">{t('home.lateSectionsNone')}</Text>}
        {sections.slice(0, SHOWN).map((s) => (
          <Group key={s.section_id} justify="space-between" wrap="nowrap" gap="sm">
            <Text fz="sm">
              {title(s)} · {s.homeroom ? localized(s.homeroom.name, locale) : t('attend.noHomeroom')}
            </Text>
            <Text fz="sm" fw={600} c={s.minutes_late === null ? 'dimmed' : 'orange.8'} style={{ whiteSpace: 'nowrap' }}>
              {s.reminded_at ? t('home.remindedAt', { time: isolate(timeOf(s.reminded_at)) }) : lateness(s)}
            </Text>
          </Group>
        ))}
        {sections.length > SHOWN && (
          <Text fz="sm" c="dimmed">
            {t('home.lateSectionsMore', { count: String(sections.length - SHOWN) })}
          </Text>
        )}
        {sections.length > 0 && <RemindButton onReminded={onReminded} />}
      </Stack>
    </Card>
  );
}

export function RemindButton({ onReminded }: { onReminded: () => void }) {
  const { t } = useTranslation();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const [result, setResult] = useState<SisModel<'TeacherReminderResult'>>();
  const remind = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setResult(await unwrap(staffApi.sis.POST('/attendance/reminders', { body: { section_ids: null } })));
      onReminded();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const lines = result && (
    [['home.remindDone', result.reminded], ['home.remindRecent', result.recently_reminded], ['home.remindNoTeacher', result.without_teacher], ['home.remindFailed', result.not_sent]] as const
  ).filter(([, count]) => count > 0);
  return (
    <div>
      <Button variant="default" loading={busy} onClick={remind} fullWidth>
        {t('home.remind')}
      </Button>
      <ErrorAlert error={error} />
      {lines && (
        <Alert mt="sm" color={result.not_sent > 0 ? 'yellow' : 'teal'} variant="light" role="status">
          {lines.length === 0 ? t('home.remindNothing') : lines.map(([key, count]) => <div key={key}>{t(key, { count: String(count) })}</div>)}
        </Alert>
      )}
    </div>
  );
}
