import { Alert, Button, Group, Modal, NativeSelect, SimpleGrid, Stack, Text, Textarea, TextInput } from '@mantine/core';
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { StudentPicker } from '../StudentPicker';
import { ProposedValue, studentFields, ownFields } from './fields';

const Self = 'self';
const isAdult = (birth: string) => {
  const day = new Date(`${birth}T00:00:00Z`);
  day.setUTCFullYear(day.getUTCFullYear() + 18);
  return day.toISOString().slice(0, 10) <= schoolToday();
};

/** طلب وصل بالهاتف أو البريد أو بحضور صاحبه: يُسجَّل بيوم وصوله، وبكيف تحققت المدرسة منه. */
export function RecordRequest({ onClose, onDone }: { onClose: () => void; onDone: (id: string) => void }) {
  const { t } = useTranslation();
  const [studentId, setStudentId] = useState<string>();
  const profile = useLoad(() => (studentId ? unwrap(staffApi.sis.GET('/students/{studentId}', { params: { path: { studentId } } })) : Promise.resolve(undefined)), [studentId]);
  return (
    <Modal opened onClose={onClose} title={t('data.record')} size="lg">
      {!studentId ? (
        <Stack>
          <Text c="dimmed" fz="sm">
            {t('data.recordHint')}
          </Text>
          <StudentPicker onPick={(s) => setStudentId(s.id)} />
        </Stack>
      ) : (
        <LoadState loaded={profile}>{(p) => (p ? <Form student={p} onDone={onDone} /> : null)}</LoadState>
      )}
    </Modal>
  );
}

function Form({ student, onDone }: { student: SisModel<'StudentProfile'>; onDone: (id: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const adult = isAdult(student.birth_date);
  const [requester, setRequester] = useState(adult ? Self : (student.guardians[0]?.profile_id ?? ''));
  const [about, setAbout] = useState<'student' | 'own'>('student');
  const [kind, setKind] = useState('access');
  const [field, setField] = useState('birth_date');
  const [value, setValue] = useState({ ar: '', en: '' });
  const [note, setNote] = useState('');
  const [identity, setIdentity] = useState('');
  const [day, setDay] = useState(schoolToday);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  // من بلغ 18 يطلب عن نفسه؛ وولي أمره يطلب عن بياناته هو فقط
  const own = requester !== Self && (adult || about === 'own');
  const fields = own ? ownFields : studentFields;
  const chosen = fields.includes(field) ? field : fields[0]!;
  const people = [
    ...(adult ? [{ value: Self, label: t('data.byStudent', { name: localized(student.legal_name, locale) }) }] : []),
    ...student.guardians.map((g) => ({ value: g.profile_id, label: `${localized(g.name, locale)} (${t(`relationship.${g.relationship}`)})` })),
  ];
  const first = new Date(Date.parse(schoolToday()) - 15 * 86_400_000).toISOString().slice(0, 10);
  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(undefined);
    try {
      const saved = await unwrap(
        staffApi.sis.POST('/data-requests', {
          body: {
            kind,
            student_id: own ? null : student.id,
            requester_profile_id: requester === Self ? null : requester,
            field: kind === 'correction' ? chosen : null,
            proposed: kind === 'correction' ? value.ar.trim() || null : null,
            proposed_en: kind === 'correction' && chosen === 'legal_name' ? value.en.trim() || null : null,
            note: note.trim() || null,
            identity_check: identity.trim(),
            received_on: day,
          },
        }),
      );
      onDone(saved.id);
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  if (people.length === 0) return <Alert color="yellow">{t('data.noRequester')}</Alert>;
  return (
    <form onSubmit={submit}>
      <Stack>
        <Text fw={600}>{localized(student.legal_name, locale)}</Text>
        <SimpleGrid cols={{ base: 1, sm: 2 }}>
          <NativeSelect label={t('data.requester')} data={people} value={requester} onChange={(e) => setRequester(e.currentTarget.value)} />
          {requester !== Self && !adult && (
            <NativeSelect
              label={t('data.about')}
              data={[{ value: 'student', label: localized(student.legal_name, locale) }, { value: 'own', label: t('data.aboutGuardian') }]}
              value={about}
              onChange={(e) => setAbout(e.currentTarget.value as 'student' | 'own')}
            />
          )}
          <NativeSelect label={t('data.kindTitle')} data={['access', 'correction', 'erasure'].map((k) => ({ value: k, label: t(`data.kind.${k}`) }))} value={kind} onChange={(e) => setKind(e.currentTarget.value)} />
          <TextInput type="date" dir="ltr" label={t('data.received')} value={day} min={first} max={schoolToday()} onChange={(e) => setDay(e.currentTarget.value)} required />
        </SimpleGrid>
        {kind === 'correction' && (
          <SimpleGrid cols={{ base: 1, sm: 2 }}>
            <NativeSelect
              label={t('data.what')}
              data={fields.map((f) => ({ value: f, label: t(`data.field.${f}`) }))}
              value={chosen}
              onChange={(e) => (setField(e.currentTarget.value), setValue({ ar: '', en: '' }))}
            />
            <ProposedValue field={chosen} value={value} onChange={setValue} />
          </SimpleGrid>
        )}
        <Textarea label={t('data.note')} value={note} onChange={(e) => setNote(e.currentTarget.value)} maxLength={500} autosize minRows={2} />
        <TextInput label={t('data.identity')} description={t('data.identityHint')} value={identity} onChange={(e) => setIdentity(e.currentTarget.value)} minLength={5} maxLength={300} required />
        <ErrorAlert error={error} />
        <Group>
          <Button type="submit" loading={busy}>
            {t('data.save')}
          </Button>
        </Group>
      </Stack>
    </form>
  );
}
