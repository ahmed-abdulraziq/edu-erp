import { Alert, Badge, Button, Checkbox, Group, Modal, NativeSelect, Paper, SegmentedControl, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized, type Locale } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { useTermName } from './results/shared';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, isolate, PageHeader } from './ui';

type Calendar = SisModel<'SchoolCalendar'>;
type Holiday = SisModel<'HolidayItem'>;

const dayText = (iso: string, locale: Locale, year: boolean) =>
  new Intl.DateTimeFormat(`${locale === 'ar' ? 'ar-SA' : 'en-GB'}-u-ca-gregory-nu-latn`, { weekday: 'long', day: 'numeric', month: 'long', year: year ? 'numeric' : undefined }).format(new Date(`${iso}T00:00:00`)).replace(',', '');

export function useRange() {
  const { locale } = useLocale();
  return (from: string, to: string) => (from === to ? dayText(from, locale, true) : `${dayText(from, locale, from.slice(0, 4) !== to.slice(0, 4))} – ${dayText(to, locale, true)}`);
}

/** تقويم المدرسة: إجازاتها وأيام الدراسة بعدها، والتذكير الآلي للمعلم. */
export function CalendarPage() {
  const { t } = useTranslation();
  const me = useMe();
  const editable = can(me, 'sis.students', 'sis.academic.manage');
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/academic/calendar')), []);
  const [changed, setChanged] = useState<Calendar>();
  const [editing, setEditing] = useState<Holiday | 'new'>();
  const [suggesting, setSuggesting] = useState(false);
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const c = changed ?? first;
        const writable = editable && c.status !== 'closed';
        const off = c.holidays.reduce((sum, h) => sum + h.days, 0);
        const done = (next: Calendar) => {
          setChanged(next);
          setEditing(undefined);
          setSuggesting(false);
        };
        return (
          <>
            <PageHeader
              title={t('calendar.title')}
              subtitle={`${t('academic.year', { code: isolate(c.code) })} · ${t('calendar.subtitle')}`}
              actions={writable && <Button onClick={() => setEditing('new')}>{t('calendar.add')}</Button>}
            />
            <Stats c={c} off={off} />
            {writable && c.suggested.length > 0 && (
              <Alert variant="light" color="blue">
                <Group justify="space-between">
                  <Text flex={1} miw={220}>
                    <b>{t('calendar.ministry', { count: String(c.suggested.length) })}</b> {t('calendar.ministryNote')}
                  </Text>
                  <Button variant="default" onClick={() => setSuggesting(true)}>
                    {t('calendar.ministryReview')}
                  </Button>
                </Group>
              </Alert>
            )}
            <Holidays c={c} onEdit={writable ? setEditing : undefined} />
            {can(me, 'sis.attendance', 'sis.academic.manage') && <AutoReminder />}
            {editing && <HolidayModal key={editing === 'new' ? 'new' : editing.id} yearId={c.academic_year_id} holiday={editing === 'new' ? undefined : editing} onClose={() => setEditing(undefined)} onDone={done} />}
            {suggesting && <SuggestedModal c={c} onClose={() => setSuggesting(false)} onDone={done} />}
          </>
        );
      }}
    </LoadState>
  );
}

function Stats({ c, off }: { c: Calendar; off: number }) {
  const { t } = useTranslation();
  const term = useTermName();
  const stat = (value: number, label: string, note: string, testId: string) => (
    <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }} data-testid={testId}>
      <Text fz={tokens.font.size.stat} fw={700} lh={1.2}>
        {value}
      </Text>
      <Text>{label}</Text>
      <Text fz="sm" c="dimmed">
        {note}
      </Text>
    </Paper>
  );
  return (
    <SimpleGrid cols={{ base: 1, sm: 3 }}>
      {stat(c.school_days, t('calendar.schoolDays'), c.terms.map((x) => t('calendar.termDays', { term: term(x.code), days: String(x.days) })).join(' · ') || t('calendar.noTerms'), 'calendar-days')}
      {stat(off, t('calendar.holidayDays'), t('calendar.noWeekend'), 'calendar-off')}
      {stat(c.absence_limit, t('calendar.limit'), t('calendar.limitNote'), 'calendar-limit')}
    </SimpleGrid>
  );
}

function KindBadge({ kind }: { kind: string }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={kind === 'official' ? 'blue' : 'gray'}>
      {t(`calendar.kind.${kind}`)}
    </Badge>
  );
}

function Holidays({ c, onEdit }: { c: Calendar; onEdit?: (h: Holiday) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const range = useRange();
  return (
    <Card>
      <CardTitle>{t('calendar.holidays')}</CardTitle>
      {c.holidays.length === 0 ? (
        <Text c="dimmed" p="lg">
          {t('calendar.none')}
        </Text>
      ) : (
        <Table.ScrollContainer minWidth={700}>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('calendar.holiday')}</Table.Th>
                <Table.Th>{t('calendar.dates')}</Table.Th>
                <Table.Th ta="center">{t('calendar.lost')}</Table.Th>
                <Table.Th>{t('calendar.kind')}</Table.Th>
                {onEdit && <Table.Th />}
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {c.holidays.map((h) => (
                <Table.Tr key={h.id}>
                  <Table.Td fw={600}>
                    {localized(h.name, locale)}
                    {h.recorded_sheets > 0 && (
                      <Text fz="xs" c={tokens.color.warning} fw={400}>
                        {t('calendar.recorded', { count: String(h.recorded_sheets) })}
                      </Text>
                    )}
                  </Table.Td>
                  <Table.Td>{range(h.starts_on, h.ends_on)}</Table.Td>
                  <Table.Td ta="center">{h.days}</Table.Td>
                  <Table.Td>
                    <KindBadge kind={h.kind} />
                  </Table.Td>
                  {onEdit && (
                    <Table.Td ta="end">
                      <Button variant="default" size="xs" onClick={() => onEdit(h)} aria-label={t('calendar.editOf', { name: localized(h.name, locale) })}>
                        {t('action.edit')}
                      </Button>
                    </Table.Td>
                  )}
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
    </Card>
  );
}

function HolidayModal({ yearId, holiday, onClose, onDone }: { yearId: string; holiday?: Holiday; onClose: () => void; onDone: (c: Calendar) => void }) {
  const { t } = useTranslation();
  const [ar, setAr] = useState(holiday?.name.ar ?? '');
  const [en, setEn] = useState(holiday?.name.en ?? '');
  const [kind, setKind] = useState(holiday?.kind ?? 'school');
  const [from, setFrom] = useState(holiday?.starts_on ?? '');
  const [to, setTo] = useState(holiday?.ends_on ?? '');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const run = async (call: () => Promise<Calendar>) => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(await call());
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  const save = () => {
    const body = { name: { ar: ar.trim(), en: en.trim() || null }, kind, starts_on: from, ends_on: to || from };
    return run(() =>
      unwrap(
        holiday
          ? staffApi.sis.PUT('/academic/holidays/{holidayId}', { params: { path: { holidayId: holiday.id } }, body })
          : staffApi.sis.POST('/academic/years/{yearId}/holidays', { params: { path: { yearId } }, body: { holidays: [body] } }),
      ),
    );
  };
  return (
    <Modal opened onClose={onClose} title={t(holiday ? 'calendar.edit' : 'calendar.add')}>
      <Stack>
        <TextInput label={t('calendar.nameAr')} value={ar} maxLength={80} onChange={(e) => setAr(e.currentTarget.value)} data-autofocus />
        <TextInput label={t('calendar.nameEn')} dir="ltr" value={en} maxLength={80} onChange={(e) => setEn(e.currentTarget.value)} />
        <SegmentedControl value={kind} onChange={setKind} data={['school', 'official'].map((k) => ({ value: k, label: t(`calendar.kindOf.${k}`) }))} />
        <Group grow>
          <TextInput type="date" dir="ltr" label={t('calendar.first')} value={from} onChange={(e) => setFrom(e.currentTarget.value)} />
          <TextInput type="date" dir="ltr" label={t('calendar.last')} value={to} min={from} onChange={(e) => setTo(e.currentTarget.value)} />
        </Group>
        <Text fz="sm" c="dimmed">
          {t('calendar.effect')}
        </Text>
        <ErrorAlert error={error} />
        <Group justify="space-between">
          <Button onClick={() => void save()} loading={busy} disabled={!ar.trim() || !from || (!!to && to < from)}>
            {t('action.save')}
          </Button>
          {holiday && (
            <Button variant="subtle" color="red" disabled={busy} onClick={() => void run(() => unwrap(staffApi.sis.DELETE('/academic/holidays/{holidayId}', { params: { path: { holidayId: holiday.id } } })))}>
              {t('calendar.remove')}
            </Button>
          )}
        </Group>
      </Stack>
    </Modal>
  );
}

/** إجازات الوزارة للعام، بتواريخ يصححها الموظف قبل الحفظ. ما لا يختاره لا يُضاف. */
function SuggestedModal({ c, onClose, onDone }: { c: Calendar; onClose: () => void; onDone: (c: Calendar) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [rows, setRows] = useState(() => c.suggested.map((s) => ({ ...s, on: true })));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const change = (i: number, next: Partial<(typeof rows)[number]>) => setRows(rows.map((r, j) => (j === i ? { ...r, ...next } : r)));
  const chosen = rows.filter((r) => r.on);
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(
        await unwrap(
          staffApi.sis.POST('/academic/years/{yearId}/holidays', {
            params: { path: { yearId: c.academic_year_id } },
            body: { holidays: chosen.map(({ name, starts_on, ends_on }) => ({ name, kind: 'official', starts_on, ends_on })) },
          }),
        ),
      );
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('calendar.ministryReview')} size="lg">
      <Stack>
        <Text fz="sm" c="dimmed">
          {t('calendar.ministrySource')}
        </Text>
        {rows.map((r, i) => {
          const name = localized(r.name, locale);
          return (
            <Group key={name} wrap="wrap" pb="sm" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
              <Checkbox flex={1} miw={170} label={name} checked={r.on} onChange={(e) => change(i, { on: e.currentTarget.checked })} />
              <TextInput type="date" dir="ltr" aria-label={t('calendar.firstOf', { name })} value={r.starts_on} disabled={!r.on} onChange={(e) => change(i, { starts_on: e.currentTarget.value })} />
              <TextInput type="date" dir="ltr" aria-label={t('calendar.lastOf', { name })} value={r.ends_on} min={r.starts_on} disabled={!r.on} onChange={(e) => change(i, { ends_on: e.currentTarget.value })} />
            </Group>
          );
        })}
        <ErrorAlert error={error} />
        <Button onClick={() => void save()} loading={busy} disabled={chosen.length === 0 || chosen.some((r) => !r.starts_on || r.ends_on < r.starts_on)}>
          {t('calendar.ministrySave', { count: String(chosen.length) })}
        </Button>
      </Stack>
    </Modal>
  );
}

/** المعلم الذي لم يسجّل حضور شعبته بعد الموعد: تصله رسالة وحدها، مرة في اليوم. */
function AutoReminder() {
  const { t } = useTranslation();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/attendance/settings')), []);
  const [saved, setSaved] = useState<SisModel<'AttendanceSettings'>>();
  const [error, setError] = useState<unknown>();
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const s = saved ?? first;
        const save = async (next: Partial<typeof s>) => {
          setError(undefined);
          try {
            setSaved(await unwrap(staffApi.sis.PUT('/attendance/settings', { body: { ...s, ...next } })));
          } catch (e) {
            setError(e);
          }
        };
        const minutes = [...new Set([15, 30, 45, 60, s.auto_remind_after])].sort((a, b) => a - b);
        return (
          <Card p="lg">
            <Group justify="space-between" align="flex-end">
              <div style={{ flex: 1, minWidth: 260 }}>
                <Text component="h2" m={0} fw={700} fz={tokens.font.size.h3}>
                  {t('calendar.remind')}
                </Text>
                <Text fz="sm" c="dimmed" mt={4}>
                  {t('calendar.remindNote', { time: isolate(s.record_by.slice(0, 5)) })}
                </Text>
              </div>
              <Group align="flex-end">
                <NativeSelect label={t('calendar.remindAfter')} value={String(s.auto_remind_after)} disabled={!s.auto_remind}
                  data={minutes.map((m) => ({ value: String(m), label: t('calendar.minutes', { count: String(m) }) }))} onChange={(e) => void save({ auto_remind_after: Number(e.currentTarget.value) })} />
                <Checkbox pb={10} label={t('calendar.remindOn')} checked={s.auto_remind} onChange={(e) => void save({ auto_remind: e.currentTarget.checked })} />
              </Group>
            </Group>
            <ErrorAlert error={error} />
          </Card>
        );
      }}
    </LoadState>
  );
}
