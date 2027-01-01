import { Button, Group, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { ErrorAlert } from '../../components/common';
import { Card, CardTitle } from './ui';

/**
 * عام دراسي بتاريخيه وفصليه. العام الأول للمدرسة يُفتح مع إنشائه؛ والتالي (after) يبقى مخططًا بشعب العام الحالي حتى
 * يُعتمد الانتقال إليه.
 */
export function CreateYear({ after, hint, onDone }: { after?: string; hint: string; onDone: () => void }) {
  const { t } = useTranslation();
  const year = after ? Number(after.slice(5)) : new Date().getFullYear();
  const [v, setV] = useState({
    code: `${year}-${year + 1}`, startsOn: `${year}-08-23`, endsOn: `${year + 1}-06-10`,
    t1End: `${year + 1}-01-07`, t2Start: `${year + 1}-01-17`,
  });
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const created = await unwrap(
        staffApi.sis.POST('/academic/years', {
          body: {
            code: v.code.trim(), starts_on: v.startsOn, ends_on: v.endsOn,
            terms: [
              { code: 'T1', starts_on: v.startsOn, ends_on: v.t1End },
              { code: 'T2', starts_on: v.t2Start, ends_on: v.endsOn },
            ],
          },
        }),
      );
      const params = { path: { yearId: created.id } };
      if (after) await unwrap(staffApi.sis.POST('/academic/years/{yearId}/copy-sections', { params }));
      else await unwrap(staffApi.sis.POST('/academic/years/{yearId}/status', { params, body: { status: 'open' } }));
      onDone();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const field = (key: keyof typeof v, label: string, type = 'date') => (
    <TextInput label={label} type={type} dir="ltr" value={v[key]} onChange={(e) => setV({ ...v, [key]: e.currentTarget.value })} />
  );
  return (
    <Card>
      <CardTitle>{t('academic.createYear')}</CardTitle>
      <Stack p="lg">
        <Text c="dimmed">{hint}</Text>
        <SimpleGrid cols={{ base: 1, sm: 3 }}>
          {field('code', t('academic.yearCode'), 'text')}
          {field('startsOn', t('academic.startsOn'))}
          {field('endsOn', t('academic.endsOn'))}
          {field('t1End', `${t('academic.term', { n: '1' })} · ${t('academic.endsOn')}`)}
          {field('t2Start', `${t('academic.term', { n: '2' })} · ${t('academic.startsOn')}`)}
        </SimpleGrid>
        <ErrorAlert error={error} />
        <Group>
          <Button onClick={save} loading={busy}>
            {t('academic.createYear')}
          </Button>
        </Group>
      </Stack>
    </Card>
  );
}
