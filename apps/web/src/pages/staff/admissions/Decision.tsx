import { Alert, Button, Checkbox, Group, SegmentedControl, Select, Stack, Text, Textarea, TextInput } from '@mantine/core';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, staffApi, unwrap } from '../../../api/client';
import { ErrorAlert } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate } from '../ui';
import { Ask, canDecide, canProcess, schoolDay, when, type Detail } from './shared';

const reasons = ['no_seats', 'age', 'assessment', 'documents', 'not_confirmed', 'other'] as const;
type Action = 'accept' | 'meeting' | 'result' | 'return' | 'waitlist' | 'decline';
const titles: Record<Action, string> = { accept: 'adm.accept', meeting: 'adm.schedule', result: 'adm.meetingResult', return: 'adm.return', waitlist: 'adm.toWaiting', decline: 'adm.decline' };

// ما يقبله الخادم من كل حالة، فلا يظهر زر لا يعمل
const allowed: Record<Action, string[]> = {
  accept: ['submitted', 'meeting', 'waitlisted'],
  meeting: ['submitted', 'waitlisted', 'meeting'],
  result: ['meeting'],
  return: ['submitted', 'waitlisted', 'meeting'],
  waitlist: ['submitted', 'meeting'],
  decline: ['submitted', 'returned', 'meeting', 'waitlisted', 'accepted'],
};

/** المقاعد الباقية وما يمكن فعله الآن. كل خطوة بنافذتها، وتصل ولي الأمر رسالتها. */
export function Decision({ detail: a, onChanged, onReload }: { detail: Detail; onChanged: (d: Detail) => void; onReload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [action, setAction] = useState<Action | null>(null);
  const meeting = a.meetings.find((m) => m.status === 'scheduled');
  const held = a.meetings.some((m) => m.status === 'attended');
  const may = (x: Action) => allowed[x].includes(a.status) && (['accept', 'waitlist', 'decline'].includes(x) ? canDecide(me) : canProcess(me));
  const pool = a.pool;
  const free = pool?.free ?? 0;
  const open = ['submitted', 'returned', 'meeting', 'waitlisted'].includes(a.status);
  const due = !!meeting && schoolDay(meeting.starts_at) <= schoolDay(new Date());
  const acceptable = !!pool && free > 0 && (!pool.needs_meeting || held);
  const button = (x: Action, props: Record<string, unknown> = {}, label = t(titles[x])) =>
    may(x) && (
      <Button variant="default" onClick={() => setAction(x)} {...props}>
        {label}
      </Button>
    );
  return (
    <>
      {meeting && (
        <Card>
          <CardTitle>{t('adm.meetingCard')}</CardTitle>
          <Stack p="lg" gap="sm">
            <div>
              <Text fw={600}>
                {t(`apply.kind.${meeting.kind}`)} · {when(meeting.starts_at, locale)}
              </Text>
              <Text c="dimmed">
                <bdi>{meeting.place}</bdi>
              </Text>
            </div>
            {due && button('result', { variant: 'filled' })}
          </Stack>
        </Card>
      )}
      <Card>
        <CardTitle>{t('adm.decision')}</CardTitle>
        <Stack p="lg" gap="sm">
          {open && (
            <div>
              <Text c={free > 0 ? 'dimmed' : tokens.color.warning} fw={free > 0 ? 400 : 600}>
                {!pool ? t('adm.poolNone') : free > 0 ? t('adm.free', { free: String(free), seats: String(pool.seats) }) : t('adm.poolFull', { seats: String(pool.seats) })}
              </Text>
              {pool?.needs_meeting && !held && <Text c="dimmed">{t('adm.needsMeeting')}</Text>}
            </div>
          )}
          {a.status === 'returned' && <Text>{t('adm.waitingHim')}</Text>}
          {button('accept', { variant: 'filled', disabled: !acceptable })}
          {button('meeting', {}, t(meeting ? 'adm.reschedule' : titles.meeting))}
          {!meeting && button('return')}
          {a.status === 'accepted' && (
            <>
              <Text c={!a.confirmed_at && a.confirm_by && a.confirm_by < schoolDay(new Date()) ? tokens.color.warning : 'dimmed'}>
                {a.confirmed_at ? t('adm.log.confirmed') : t('adm.confirmBy', { date: formatDate(a.confirm_by, locale) })}
              </Text>
              {canProcess(me) && (
                <Button component={Link} to={`/admissions/${a.id}/register`}>
                  {t('adm.registerNow')}
                </Button>
              )}
              {!a.confirmed_at && canProcess(me) && (
                <Text fz="sm" c="dimmed">
                  {t('adm.registerUnconfirmed')}
                </Text>
              )}
            </>
          )}
          {a.student_id && (
            <Button component={Link} to={`/students/${a.student_id}`}>
              {t('adm.openStudent')}
            </Button>
          )}
          {(may('waitlist') || may('decline')) && (
            <Group gap="sm" wrap="nowrap">
              {button('waitlist', { flex: 1 })}
              {button('decline', { c: 'red.8', flex: 1 })}
            </Group>
          )}
          {a.decline_reason && (
            <Text>
              {t('adm.reasonLabel')}: {t(`adm.reason.${a.decline_reason}`)}
            </Text>
          )}
          {a.deletes_on && <Text c="dimmed">{t('adm.deletesOn', { date: formatDate(a.deletes_on, locale) })}</Text>}
          {open && (canProcess(me) || canDecide(me)) && (
            <Text fz="sm" c="dimmed">
              {t('adm.notice')}
            </Text>
          )}
        </Stack>
      </Card>
      <Ask title={action ? t(action === 'meeting' && meeting ? 'adm.reschedule' : titles[action]) : ''} opened={action !== null} onClose={() => setAction(null)}>
        {action && (
          <ActionForm
            action={action}
            detail={a}
            onDone={(d) => {
              setAction(null);
              onChanged(d);
            }}
            onReload={() => {
              setAction(null);
              onReload();
            }}
          />
        )}
      </Ask>
    </>
  );
}

function ActionForm({ action, detail: a, onDone, onReload }: { action: Action; detail: Detail; onDone: (d: Detail) => void; onReload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const last = a.meetings.find((m) => m.status === 'scheduled');
  const [message, setMessage] = useState('');
  const [internal, setInternal] = useState('');
  const [reason, setReason] = useState<string | null>(null);
  const [kind, setKind] = useState(last?.kind ?? 'interview');
  const [at, setAt] = useState('');
  const [place, setPlace] = useState(last?.place ?? '');
  const [attended, setAttended] = useState(true);
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const path = { params: { path: { id: a.id } } };
  const version = a.version;
  const send = () => {
    const text = message.trim() || null;
    switch (action) {
      case 'accept':
        return staffApi.sis.POST('/admissions/{id}/accept', { ...path, body: { version, message: text } });
      case 'waitlist':
        return staffApi.sis.POST('/admissions/{id}/waitlist', { ...path, body: { version, message: text } });
      case 'return':
        return staffApi.sis.POST('/admissions/{id}/return', { ...path, body: { version, message: text } });
      case 'decline':
        return staffApi.sis.POST('/admissions/{id}/decline', { ...path, body: { version, reason, message: text, internal_note: internal.trim() || null } });
      case 'meeting': // ما يُكتب هنا توقيت المدرسة، أيًا كان توقيت الجهاز
        return staffApi.sis.POST('/admissions/{id}/meeting', { ...path, body: { version, kind, starts_at: `${at}:00+03:00`, place: place.trim(), message: text } });
      case 'result':
        return staffApi.sis.POST('/admissions/{id}/meeting-result', { ...path, body: { version, attended, note: note.trim() || null } });
    }
  };
  const submit = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(await unwrap(send()));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  const moved = error instanceof ApiError && ['stale_version', 'application_status'].includes(error.code);
  const ready = action === 'return' ? message.trim().length >= 3 : action === 'decline' ? !!reason : action === 'meeting' ? !!at && new Date(`${at}:00+03:00`) > new Date() && place.trim().length >= 2 : true;
  const box = (label: string, value: string, set: (v: string) => void, max: number, hint?: string, required = false): ReactNode => (
    <Textarea label={label} description={hint} value={value} onChange={(e) => set(e.currentTarget.value)} maxLength={max} autosize minRows={2} required={required} />
  );
  return (
    <form onSubmit={(e) => (e.preventDefault(), void submit())}>
      <Stack>
        {action === 'accept' && (
          <Text>
            {localized(a.grade, locale)} · {t('adm.acceptText')}
          </Text>
        )}
        {action === 'waitlist' && <Text>{t('adm.waitText')}</Text>}
        {action === 'return' && box(t('adm.returnWhat'), message, setMessage, 500, t('adm.returnHint'), true)}
        {action === 'decline' && (
          <>
            <Text>{t('adm.declineText')}</Text>
            <Select label={t('adm.reasonLabel')} data={reasons.map((r) => ({ value: r, label: t(`adm.reason.${r}`) }))} value={reason} onChange={setReason} required />
            {box(t('adm.internalNote'), internal, setInternal, 1000)}
            <Text fz="sm" c="dimmed">
              {t('adm.reasonPrivate')}
            </Text>
          </>
        )}
        {action === 'meeting' && (
          <>
            <SegmentedControl aria-label={t('adm.meetingKind')} value={kind} onChange={setKind} data={[{ value: 'interview', label: t('apply.kind.interview') }, { value: 'test', label: t('apply.kind.test') }]} />
            <TextInput type="datetime-local" label={t('adm.meetingAt')} value={at} onChange={(e) => setAt(e.currentTarget.value)} required />
            <TextInput label={t('adm.meetingPlace')} value={place} onChange={(e) => setPlace(e.currentTarget.value)} maxLength={200} required />
          </>
        )}
        {action === 'result' && (
          <>
            <Checkbox label={t('adm.attended')} checked={attended} onChange={(e) => setAttended(e.currentTarget.checked)} />
            {box(t('adm.meetingNote'), note, setNote, 1000)}
          </>
        )}
        {['accept', 'waitlist', 'decline'].includes(action) && box(t('adm.messageOptional'), message, setMessage, 500)}
        {action === 'meeting' && box(t('adm.meetingMessage'), message, setMessage, 500)}
        <ErrorAlert error={error} />
        {moved && (
          <Alert color="blue" variant="light">
            <Button size="xs" onClick={onReload}>
              {t('adm.reload')}
            </Button>
          </Alert>
        )}
        <Button type="submit" loading={busy} disabled={!ready || moved} color={action === 'decline' ? 'red' : undefined}>
          {t(action === 'result' ? 'action.save' : titles[action])}
        </Button>
      </Stack>
    </form>
  );
}
