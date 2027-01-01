import { Button, Group, NativeSelect, Radio, SimpleGrid, Stack, Text, Textarea } from '@mantine/core';
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { studentApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { openLink } from '../../components/download';
import { useLocale } from '../../components/locale';
import { tokens } from '../../theme/tokens';
import { ProposedValue, studentFields } from '../staff/privacy/fields';
import { kindText } from '../staff/privacy/shared';
import { Card, CardTitle, formatDate } from '../staff/ui';
import { Head } from './StudentPortal';

type Row = SisModel<'DataRequestRow'>;

/** من بلغ 18 يطلب بياناته بنفسه. ومن دونها يطلبها ولي أمره من تطبيقه. */
export function StudentDataPage() {
  const { t } = useTranslation();
  const loaded = useLoad(() => unwrap(studentApi.sis.GET('/student/data-requests')), []);
  return (
    <>
      <Head title={t('mydata.title')} note={t('mydata.note')} back />
      <LoadState loaded={loaded}>
        {({ subjects: [self], requests }) => (
          <>
            {self && (self.adult ? <Ask self={self} onSent={loaded.reload} /> : <Card p="lg">{t('mydata.minor')}</Card>)}
            {requests.length > 0 && (
              <Card>
                <CardTitle>{t('mydata.mine')}</CardTitle>
                {requests.map((r) => (
                  <Mine key={r.id} request={r} onChange={loaded.reload} />
                ))}
              </Card>
            )}
          </>
        )}
      </LoadState>
    </>
  );
}

function Ask({ self, onSent }: { self: SisModel<'DataSubject'>; onSent: () => void }) {
  const { t } = useTranslation();
  const [kind, setKind] = useState('access');
  const [field, setField] = useState('legal_name');
  const [value, setValue] = useState({ ar: '', en: '' });
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const correction = kind === 'correction';
  const send = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(
        studentApi.sis.POST('/student/data-requests', {
          body: {
            kind,
            student_id: self.student_id,
            field: correction ? field : null,
            proposed: correction ? value.ar.trim() || null : null,
            proposed_en: correction && field === 'legal_name' ? value.en.trim() || null : null,
            note: note.trim() || null,
          },
        }),
      );
      setNote('');
      onSent();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card>
      <form onSubmit={send}>
        <Stack p="lg">
          <Radio.Group label={t('mydata.ask')} value={kind} onChange={setKind}>
            <Stack gap="xs" mt="xs">
              {['access', 'correction', 'erasure'].map((k) => (
                <Radio key={k} value={k} label={t(`data.kind.${k}`)} description={t(`mydata.what.${k}`)} />
              ))}
            </Stack>
          </Radio.Group>
          {correction && (
            <SimpleGrid cols={{ base: 1, xs: 2 }}>
              <NativeSelect
                label={t('data.what')}
                data={studentFields.map((f) => ({ value: f, label: t(`data.field.${f}`) }))}
                value={field}
                onChange={(e) => (setField(e.currentTarget.value), setValue({ ar: '', en: '' }))}
              />
              <ProposedValue field={field} value={value} onChange={setValue} />
            </SimpleGrid>
          )}
          <Textarea label={t('mydata.toSchool')} value={note} onChange={(e) => setNote(e.currentTarget.value)} maxLength={500} autosize minRows={2} />
          <ErrorAlert error={error} />
          <Group>
            <Button type="submit" loading={busy}>
              {t('mydata.send')}
            </Button>
          </Group>
        </Stack>
      </form>
    </Card>
  );
}

function Mine({ request: r, onChange }: { request: Row; onChange: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [error, setError] = useState<unknown>();
  const params = { path: { requestId: r.id } };
  const act = async (work: () => Promise<unknown>) => {
    setError(undefined);
    try {
      await work();
      onChange();
    } catch (e) {
      setError(e);
    }
  };
  const ready = r.kind === 'access' && r.status === 'done' && r.file_until;
  return (
    <Stack p="lg" gap="xs" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
      <Group justify="space-between">
        <div>
          <Text fw={600}>{kindText(t, r)}</Text>
          <Text fz="sm" c="dimmed">
            {r.status === 'open' ? t('mydata.answerBy', { date: formatDate(r.due_on, locale) }) : ready ? t('data.copy.until', { date: formatDate(r.file_until, locale) }) : t(`data.status.${r.status}`)}
          </Text>
          {(r.answer ?? r.extension_reason) && <Text fz="sm">{r.answer ?? r.extension_reason}</Text>}
        </div>
        {ready && <Button onClick={() => act(() => openLink(unwrap(studentApi.sis.POST('/student/data-requests/{requestId}/file', { params }))))}>{t('data.copy.download')}</Button>}
        {r.status === 'open' && (
          <Button variant="default" onClick={() => act(() => unwrap(studentApi.sis.POST('/student/data-requests/{requestId}/cancel', { params })))}>
            {t('mydata.cancel')}
          </Button>
        )}
      </Group>
      <ErrorAlert error={error} />
    </Stack>
  );
}
