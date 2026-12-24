import { Button, Checkbox, Group, Modal, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate } from '../ui';
import { canApprove, parseMark } from './shared';

type StudentRecord = SisModel<'StudentRecord'>;
const orders = [10, 11, 12] as const;

/** للثانوي وحده: المعدل التراكمي 20/40/40 وسنواته، والعمل التطوعي منفصلًا عنه. */
export function AcademicRecordCard({ studentId }: { studentId: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const editor = canApprove(useMe());
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/students/{studentId}/academic-record', { params: { path: { studentId } } })), [studentId]);
  const [current, setCurrent] = useState<StudentRecord>();
  const [editing, setEditing] = useState<'prior' | 'volunteer' | null>(null);
  const [error, setError] = useState<unknown>();
  const done = (r: StudentRecord) => {
    setCurrent(r);
    setEditing(null);
  };
  const remove = async (entryId: string) => {
    setError(undefined);
    try {
      setCurrent(await unwrap(staffApi.sis.DELETE('/students/{studentId}/volunteer-work/{entryId}', { params: { path: { studentId, entryId } } })));
    } catch (e) {
      setError(e);
    }
  };
  return (
    <LoadState loaded={loaded}>
      {(fetched) => {
        const { record, volunteer_work } = current ?? fetched;
        const cumulative = record.cumulative;
        return (
          <Card role="group" aria-label={t('record.title')}>
            <CardTitle
              actions={
                editor && (
                  <Button size="xs" variant="default" onClick={() => setEditing('prior')}>
                    {t('record.editPrior')}
                  </Button>
                )
              }
            >
              {t('record.title')}
            </CardTitle>
            <SimpleGrid cols={{ base: 2, sm: 4 }} p="lg">
              <div>
                <Text fz="sm" c="dimmed">
                  {t('record.cumulative')}
                </Text>
                <Text fz={tokens.font.size.stat} fw={700} data-testid="cumulative">
                  {cumulative?.value ?? '—'}
                </Text>
                <Text fz="sm" c="dimmed">
                  {cumulative?.value == null ? t('record.none') : !cumulative.complete && t('record.soFar')}
                </Text>
              </div>
              {(cumulative?.years ?? []).map((y) => (
                <div key={y.grade_order}>
                  <Text fz="sm" c="dimmed">
                    {t(`record.grade.${y.grade_order}`)}
                  </Text>
                  <Text fz={tokens.font.size.h2} fw={600}>
                    {y.average ?? '—'}
                  </Text>
                  <Text fz="sm" c="dimmed">
                    {[y.source !== 'excluded' && t('record.weight', { weight: String(y.weight) }), y.school_name || t(`record.source.${y.source}`)].filter(Boolean).join(' · ')}
                  </Text>
                </div>
              ))}
            </SimpleGrid>
            <Stack p="lg" gap="xs" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
              <Group justify="space-between">
                <div>
                  <Text fw={600}>{t('record.volunteer')}</Text>
                  <Text fz="sm" c="dimmed">
                    {record.volunteer
                      ? `${t('record.hours', { hours: String(record.volunteer.hours) })} · ${t('record.volunteerScore', { score: String(record.volunteer.score) })}`
                      : t('record.volunteerNone')}
                  </Text>
                </div>
                {editor && (
                  <Button size="xs" variant="light" onClick={() => setEditing('volunteer')}>
                    {t('record.addVolunteer')}
                  </Button>
                )}
              </Group>
              <ErrorAlert error={error} />
              {volunteer_work.map((v) => (
                <Group key={v.id} justify="space-between" py={6} style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
                  <Text>
                    <bdi>{v.activity}</bdi> · {formatDate(v.done_on, locale)} · {t('record.hoursField')}: {v.hours}
                  </Text>
                  {editor && (
                    <Button size="compact-sm" variant="subtle" color="red" onClick={() => void remove(v.id)} aria-label={t('record.removeLabel', { activity: v.activity })}>
                      {t('action.remove')}
                    </Button>
                  )}
                </Group>
              ))}
            </Stack>
            <Modal opened={editing === 'prior'} onClose={() => setEditing(null)} title={t('record.editPrior')} size="lg">
              <PriorYears studentId={studentId} record={record} onDone={done} />
            </Modal>
            <Modal opened={editing === 'volunteer'} onClose={() => setEditing(null)} title={t('record.addVolunteer')}>
              <AddVolunteer studentId={studentId} onDone={done} />
            </Modal>
          </Card>
        );
      }}
    </LoadState>
  );
}

function useSave(onDone: (r: StudentRecord) => void) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async (call: Promise<StudentRecord>) => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(await call);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return { busy, error, save };
}

function PriorYears({ studentId, record, onDone }: { studentId: string; record: StudentRecord['record']; onDone: (r: StudentRecord) => void }) {
  const { t } = useTranslation();
  const known = new Map((record.cumulative?.years ?? []).map((y) => [y.grade_order, y]));
  // سنة نُشرت هنا معدلها من نتائجها: لا تُكتب باليد
  const editable = orders.filter((o) => known.get(o)?.source !== 'published');
  const [rows, setRows] = useState(() => editable.map((o) => ({ order: o, average: String(known.get(o)?.average ?? ''), abroad: known.get(o)?.source === 'excluded', school: known.get(o)?.school_name ?? '' })));
  const { busy, error, save } = useSave(onDone);
  const set = (order: number, change: object) => setRows(rows.map((r) => (r.order === order ? { ...r, ...change } : r)));
  const valid = rows.every((r) => r.abroad || (parseMark(r.average, 100) !== undefined && !parseMark(r.average, 100)?.absence));
  return (
    <Stack>
      <Text c="dimmed">{t('record.priorHint')}</Text>
      {rows.map((r) => (
        <Group key={r.order} align="flex-end" role="group" aria-label={t(`record.grade.${r.order}`)}>
          <TextInput label={`${t(`record.grade.${r.order}`)} · ${t('record.average')}`} value={r.abroad ? '' : r.average} onChange={(e) => set(r.order, { average: e.currentTarget.value })} disabled={r.abroad} inputMode="decimal" w={190} />
          <TextInput label={t('record.school')} value={r.school} onChange={(e) => set(r.order, { school: e.currentTarget.value })} maxLength={120} style={{ flex: 1 }} />
          <Checkbox label={t('record.abroad')} checked={r.abroad} onChange={(e) => set(r.order, { abroad: e.currentTarget.checked })} mb={10} />
        </Group>
      ))}
      <ErrorAlert error={error} />
      <Button
        style={{ alignSelf: 'flex-start' }}
        loading={busy}
        disabled={!valid || rows.length === 0}
        onClick={() =>
          void save(
            unwrap(
              staffApi.sis.PUT('/students/{studentId}/prior-years', {
                params: { path: { studentId } },
                body: { years: rows.map((r) => ({ grade_order: r.order, average: r.abroad ? null : (parseMark(r.average, 100)?.score ?? null), excluded: r.abroad, school_name: r.school.trim() || null })) },
              }),
            ),
          )
        }
      >
        {t('action.save')}
      </Button>
    </Stack>
  );
}

function AddVolunteer({ studentId, onDone }: { studentId: string; onDone: (r: StudentRecord) => void }) {
  const { t } = useTranslation();
  const [activity, setActivity] = useState('');
  const [doneOn, setDoneOn] = useState('');
  const [hours, setHours] = useState('');
  const { busy, error, save } = useSave(onDone);
  const count = parseMark(hours, 200)?.score;
  return (
    <Stack>
      <TextInput label={t('record.activity')} value={activity} onChange={(e) => setActivity(e.currentTarget.value)} maxLength={200} required />
      <Group grow align="flex-start">
        <TextInput type="date" label={t('record.doneOn')} value={doneOn} onChange={(e) => setDoneOn(e.currentTarget.value)} max={new Date().toISOString().slice(0, 10)} required />
        <TextInput label={t('record.hoursField')} value={hours} onChange={(e) => setHours(e.currentTarget.value)} inputMode="decimal" required />
      </Group>
      <ErrorAlert error={error} />
      <Button
        style={{ alignSelf: 'flex-start' }}
        loading={busy}
        disabled={activity.trim().length < 2 || !doneOn || !count}
        onClick={() => void save(unwrap(staffApi.sis.POST('/students/{studentId}/volunteer-work', { params: { path: { studentId } }, body: { activity: activity.trim(), done_on: doneOn, hours: count! } })))}
      >
        {t('action.add')}
      </Button>
    </Stack>
  );
}
