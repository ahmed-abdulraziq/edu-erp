import { Alert, Anchor, Button, FileButton, Group, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { tokens } from '../../../theme/tokens';
import { Card, CardTitle, PageHeader } from '../ui';

type Settings = SisModel<'DocumentSettings'>;

/** ما يظهر على كل وثيقة: شعار المدرسة ومن يوقّع. */
export function DocumentSettingsPage() {
  const { t } = useTranslation();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/document-settings')), []);
  return (
    <>
      <div>
        <Anchor component={Link} to="/documents" fz="sm">
          {t('docs.title')}
        </Anchor>
        <PageHeader title={t('docset.title')} subtitle={t('docset.subtitle')} />
      </div>
      <LoadState loaded={loaded}>{(data) => <Form fetched={data} />}</LoadState>
    </>
  );
}

function Form({ fetched }: { fetched: Settings }) {
  const { t } = useTranslation();
  const [data, setData] = useState(fetched);
  const [name, setName] = useState({ ar: fetched.signatory_name?.ar ?? '', en: fetched.signatory_name?.en ?? '' });
  const [title, setTitle] = useState({ ar: fetched.signatory_title?.ar ?? '', en: fetched.signatory_title?.en ?? '' });
  const [busy, setBusy] = useState<string>();
  const [error, setError] = useState<{ at: string; error: unknown }>();
  const [saved, setSaved] = useState(false);
  const run = async (at: string, call: () => Promise<Settings>) => {
    setBusy(at);
    setError(undefined);
    setSaved(false);
    try {
      setData(await call());
      setSaved(at === 'signatory');
    } catch (e) {
      setError({ at, error: e });
    } finally {
      setBusy(undefined);
    }
  };
  const upload = (file: File | null) => {
    if (!file) return;
    const form = new FormData();
    form.append('file', file);
    void run('logo', () => unwrap(staffApi.sis.POST('/document-settings/logo', { body: { file: file.name }, bodySerializer: () => form })));
  };
  const text = (v: { ar: string; en: string }) => ({ ar: v.ar.trim() || null, en: v.en.trim() || null });
  return (
    <SimpleGrid cols={{ base: 1, md: 2 }} style={{ alignItems: 'start' }}>
      <Card>
        <CardTitle>{t('docset.logo')}</CardTitle>
        <Stack p="lg">
          {data.logo && <img src={`/api/sis/${data.logo.path}`} alt={t('docset.logo')} style={{ maxWidth: 160, maxHeight: 120, objectFit: 'contain', alignSelf: 'flex-start' }} />}
          <Text c="dimmed">{t('docset.logoHint')}</Text>
          <Group>
            <FileButton onChange={upload} accept="image/png,image/jpeg,image/webp" inputProps={{ 'aria-label': t('docset.choose') }}>
              {(props) => (
                <Button {...props} loading={busy === 'logo'} variant={data.logo ? 'default' : 'filled'}>
                  {t('docset.choose')}
                </Button>
              )}
            </FileButton>
            {data.logo && (
              <Button variant="subtle" color="red" disabled={!!busy} onClick={() => void run('logo', () => unwrap(staffApi.sis.DELETE('/document-settings/logo')))}>
                {t('docset.remove')}
              </Button>
            )}
          </Group>
          {error?.at === 'logo' && <ErrorAlert error={error.error} />}
          <Alert variant="light" color="gray" style={{ borderRadius: tokens.radius.sm }}>
            {t('docset.logoRule')}
          </Alert>
        </Stack>
      </Card>
      <Card>
        <CardTitle>{t('docset.signatory')}</CardTitle>
        <Stack p="lg">
          <TextInput label={t('docset.nameAr')} value={name.ar} onChange={(e) => setName({ ...name, ar: e.currentTarget.value })} maxLength={100} dir="rtl" />
          <TextInput label={t('docset.nameEn')} value={name.en} onChange={(e) => setName({ ...name, en: e.currentTarget.value })} maxLength={100} dir="ltr" />
          <TextInput label={t('docset.titleAr')} value={title.ar} onChange={(e) => setTitle({ ...title, ar: e.currentTarget.value })} maxLength={100} dir="rtl" />
          <TextInput label={t('docset.titleEn')} value={title.en} onChange={(e) => setTitle({ ...title, en: e.currentTarget.value })} maxLength={100} dir="ltr" />
          {error?.at === 'signatory' && <ErrorAlert error={error.error} />}
          <Group>
            <Button loading={busy === 'signatory'} disabled={!name.ar.trim() || !title.ar.trim()} onClick={() => void run('signatory', () => unwrap(staffApi.sis.PUT('/document-settings/signatory', { body: { name: text(name), title: text(title) } })))}>
              {t('action.save')}
            </Button>
            {saved && (
              <Text c="teal.8" role="status">
                {t('action.saved')}
              </Text>
            )}
          </Group>
        </Stack>
      </Card>
    </SimpleGrid>
  );
}
