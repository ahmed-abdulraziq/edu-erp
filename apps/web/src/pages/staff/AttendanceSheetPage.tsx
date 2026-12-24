import { Alert, Anchor, Button, Chip, Group, NumberInput, Stack, Text, TextInput, UnstyledButton } from '@mantine/core';
import { useEffect, useMemo, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, errorText, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import './attendance.css';
import { isTeacher, schoolToday, statuses, statusColor, useStatusText, type Status } from './attendance';
import { useSectionTitle } from './AttendancePage';
import { datesOf } from './dates';
import { timeOf } from './money';
import { useMe } from './StaffShell';
import { isolate } from './ui';

type Sheet = SisModel<'AttendanceSheet'>;
type Mark = { status: Status; minutes: number | null };
type Marks = Record<string, Mark>;

const minuteChoices = [5, 10, 15, 20, 30, 45];
const defaultMinutes = 10;

/** ما في الكشف، ومن لا حالة له حاضر إلى أن يُغيَّر: المعلم يعلّم الغائبين وحدهم. */
const marksOf = (sheet: Sheet, kept: Marks = {}): Marks =>
  Object.fromEntries(sheet.students.map((s) => [s.student_id, kept[s.student_id] ?? { status: (s.status as Status | null) ?? 'present', minutes: s.minutes_late }]));

const same = (sheet: Sheet, marks: Marks) => sheet.version !== null && sheet.students.every((s) => s.status === marks[s.student_id]?.status && s.minutes_late === marks[s.student_id]?.minutes);

export function AttendanceSheetPage() {
  const { sectionId = '' } = useParams();
  const [params] = useSearchParams();
  const date = params.get('date') ?? schoolToday();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/attendance/sections/{sectionId}/days/{date}', { params: { path: { sectionId, date } } })), [sectionId, date]);
  return <LoadState loaded={loaded}>{(sheet) => <SheetForm key={`${sectionId}:${date}`} fetched={sheet} sectionId={sectionId} date={date} />}</LoadState>;
}

/** كشف الشعبة كما في لوحة الشاشات، للجوال أولًا: أعداد الحالات فوق، وأربعة أزرار لكل طالب، والحفظ ثابت تحت. */
function SheetForm({ fetched, sectionId, date }: { fetched: Sheet; sectionId: string; date: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const navigate = useNavigate();
  const text = useStatusText();
  const title = useSectionTitle();
  const [sheet, setSheet] = useState(fetched);
  const [marks, setMarks] = useState<Marks>(() => marksOf(fetched));
  const [touched, setTouched] = useState(false);
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const girls = sheet.section.gender === 'girls';
  const editable = sheet.section.can_record;
  const saved = useMemo(() => same(sheet, marks), [sheet, marks]);
  const unsaved = touched && !saved;
  const outdated = error instanceof ApiError && ['attendance_changed', 'roster_changed'].includes(error.code);
  const { gregorian, hijri } = datesOf(new Date(`${date}T00:00:00`), locale);
  const back = isTeacher(me) ? '/' : `/attendance${date === schoolToday() ? '' : `?date=${date}`}`;

  useEffect(() => {
    if (!unsaved) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    window.addEventListener('beforeunload', warn);
    return () => window.removeEventListener('beforeunload', warn);
  }, [unsaved]);

  const leave = (to: string) => {
    if (!unsaved || window.confirm(t('attend.leave'))) navigate(to);
  };
  const mark = (student: string, value: Mark) => {
    setMarks((m) => ({ ...m, [student]: value }));
    setTouched(true);
    if (!outdated) setError(undefined);
  };
  const path = { sectionId, date };
  const of = (student: string): Mark => marks[student] ?? { status: 'present', minutes: null };

  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const body = { version: sheet.version, marks: sheet.students.map((s) => ({ student_id: s.student_id, status: of(s.student_id).status, minutes_late: of(s.student_id).minutes })) };
      const next = await unwrap(staffApi.sis.PUT('/attendance/sections/{sectionId}/days/{date}', { params: { path }, body }));
      setSheet(next);
      setMarks(marksOf(next));
      setTouched(false);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  /** طالب انضم أو غادر: ما اختاره المعلم للباقين يبقى. ومن حفظ غيره كشفه يرى المحفوظ. */
  const refresh = async () => {
    setBusy(true);
    try {
      const next = await unwrap(staffApi.sis.GET('/attendance/sections/{sectionId}/days/{date}', { params: { path } }));
      const keep = error instanceof ApiError && error.code === 'roster_changed';
      setSheet(next);
      setMarks(marksOf(next, keep ? marks : {}));
      setTouched(keep);
      setError(undefined);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  const reason = sheet.in_year ? (isTeacher(me) && date !== schoolToday() ? 'day_closed' : isTeacher(me) ? 'homeroom_records' : null) : 'outside_year';
  const count = (status: Status) => sheet.students.filter((s) => marks[s.student_id]?.status === status).length;
  const savedAt = sheet.updated_at ?? sheet.recorded_at;

  return (
    <div style={{ maxWidth: 720, width: '100%', marginInline: 'auto' }}>
      <header>
        <Group justify="space-between" align="flex-end" gap="xs">
          <div>
            <Anchor component="button" type="button" fz="sm" onClick={() => leave(back)}>
              {t('attend.back')}
            </Anchor>
            <Text component="h1" fz={tokens.font.size.h1} fw={700} m={0}>
              {title(sheet.section)}
            </Text>
            <Text fz="sm" c="dimmed" data-testid="sheet-date">
              {t('attend.dates', { gregorian, hijri })}
            </Text>
          </div>
          <TextInput
            type="date"
            dir="ltr"
            size="xs"
            aria-label={t('attend.date')}
            value={date}
            max={schoolToday()}
            onChange={(e) => e.currentTarget.value && leave(`/attendance/${sectionId}?date=${e.currentTarget.value}`)}
          />
        </Group>
      </header>
      <div className="attendance-counts" data-testid="sheet-counts">
        {statuses.map((status) => (
          <div key={status} style={{ background: statusColor[status].bg, borderRadius: tokens.radius.sm, padding: '6px 0', textAlign: 'center' }}>
            <Text fz={18} fw={700} lh={1.2} c={statusColor[status].fg}>
              {count(status)}
            </Text>
            <Text fz="xs">{text(status, girls)}</Text>
          </div>
        ))}
      </div>
      {!sheet.is_school_day && sheet.in_year && (
        <Alert color="yellow" variant="light" mb="sm">
          {sheet.holiday ? t('attend.holiday', { name: localized(sheet.holiday, locale) }) : t('attend.notSchoolDay')}
        </Alert>
      )}
      {!editable && (
        <Alert color="gray" variant="light" mb="sm">
          {t('attend.readOnly', { reason: reason ? t(`error.${reason}`) : t('error.forbidden') })}
        </Alert>
      )}
      <Stack gap={6} component="ul" m={0} p={0} style={{ listStyle: 'none' }}>
        {sheet.students.map((s) => (
          <Row
            key={s.student_id}
            name={localized(s.name, locale)}
            added={sheet.version !== null && s.status === null}
            value={of(s.student_id)}
            girls={girls}
            editable={editable}
            onChange={(value) => mark(s.student_id, value)}
          />
        ))}
      </Stack>
      {editable && (
        <footer className="attendance-footer">
          <div aria-live="polite">
            {error ? (
              outdated ? (
                <Alert color="red" variant="light" role="alert" mb="xs">
                  {errorText(error)}{' '}
                  <Anchor component="button" type="button" fz="sm" fw={600} onClick={refresh}>
                    {t('attend.refresh')}
                  </Anchor>
                </Alert>
              ) : (
                <ErrorAlert error={error} />
              )
            ) : (
              <Text fz="sm" mb={8} c={saved ? tokens.color.success : 'dimmed'} data-testid="sheet-state">
                {saved && savedAt ? (
                  <>
                    {t('attend.savedAt', { time: isolate(timeOf(savedAt)) })}
                    {sheet.absent_notified > 0 && ` · ${t('attend.notified', { count: String(sheet.absent_notified) })}`}
                  </>
                ) : (
                  <>
                    {unsaved && sheet.version !== null && `${t('attend.unsaved')} · `}
                    {t('attend.hint')}
                  </>
                )}
              </Text>
            )}
            {saved && sheet.absent_without_guardian > 0 && (
              <Text fz="sm" mb={8} c={tokens.color.warning}>
                {t('attend.noGuardian', { count: String(sheet.absent_without_guardian) })}
              </Text>
            )}
          </div>
          <Button fullWidth size="lg" radius="lg" loading={busy} disabled={saved || outdated || sheet.students.length === 0} onClick={save}>
            {t('attend.save')}
          </Button>
        </footer>
      )}
      {sheet.recorded_by && !isTeacher(me) && (
        <Text fz="xs" c="dimmed" ta="center" mt="sm">
          {t('attend.by', { name: localized(sheet.recorded_by, locale) })}
        </Text>
      )}
      {!editable && sheet.version === null && sheet.students.length > 0 && (
        <Text fz="sm" c="dimmed" ta="center" mt="md">
          {t('attend.waiting')} · <Link to={back}>{t('attend.back')}</Link>
        </Text>
      )}
    </div>
  );
}

function Row({ name, added, value, girls, editable, onChange }: { name: string; added: boolean; value: Mark; girls: boolean; editable: boolean; onChange: (value: Mark) => void }) {
  const { t } = useTranslation();
  const text = useStatusText();
  return (
    <li className="attendance-row">
      <Group wrap="nowrap" gap="xs">
        <div style={{ flex: 1, minWidth: 0 }}>
          <Text fz="sm" fw={500} lineClamp={2} lh={1.4}>
            {name}
          </Text>
          {added && (
            <Text fz="xs" c={tokens.color.warning}>
              {t('attend.new')}
            </Text>
          )}
        </div>
        <Group role="group" aria-label={name} gap={3} wrap="nowrap">
          {statuses.map((status) => {
            const on = value.status === status;
            const color = statusColor[status];
            return (
              <UnstyledButton
                key={status}
                className="attendance-option"
                aria-pressed={on}
                disabled={!editable}
                onClick={() => onChange({ status, minutes: status === 'late' ? (value.minutes ?? defaultMinutes) : null })}
                style={on ? { background: color.bg, color: color.fg, border: `1.5px solid ${color.fg}`, fontWeight: 600 } : undefined}
              >
                {text(status, girls)}
              </UnstyledButton>
            );
          })}
        </Group>
      </Group>
      {value.status === 'late' && (
        <Group gap={6} mt={8} role="group" aria-label={t('attend.minutes', { name })}>
          {editable &&
            minuteChoices.map((m) => (
              <Chip key={m} size="xs" color={tokens.color.warning} checked={value.minutes === m} onChange={() => onChange({ status: 'late', minutes: m })}>
                {m}
              </Chip>
            ))}
          <NumberInput
            size="xs"
            w={76}
            min={1}
            max={480}
            allowDecimal={false}
            allowNegative={false}
            clampBehavior="strict"
            aria-label={t('attend.minutes', { name })}
            disabled={!editable}
            value={value.minutes ?? defaultMinutes}
            onChange={(v) => typeof v === 'number' && v >= 1 && onChange({ status: 'late', minutes: v })}
          />
          <Text fz="xs" c="dimmed">
            {t('attend.minutesUnit')}
          </Text>
        </Group>
      )}
    </li>
  );
}
