import { Alert, Anchor, Button, FileButton, Group, SimpleGrid, Stack, Text, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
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
  const { locale } = useLocale();
  const [busy, setBusy] = useState<string>();
  const [error, setError] = useState<unknown>();
  const run = async (at: string, call: () => Promise<Settings>) => {
    setBusy(at);
    setError(undefined);
    try {
      setData(await call());
    } catch (e) {
      setError(e);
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
          <ErrorAlert error={error} />
          <Alert variant="light" color="gray" style={{ borderRadius: tokens.radius.sm }}>
            {t('docset.logoRule')}
          </Alert>
        </Stack>
      </Card>
      <Stack gap="lg">
        <Signatory title={t(data.campuses.length > 0 ? 'docset.signatoryAll' : 'docset.signatory')} campus={null} name={data.signatory_name} position={data.signatory_title} onSaved={setData} />
        {data.campuses.map((c) => (
          <Signatory key={c.campus_id} title={t('docset.signatoryOf', { campus: localized(c.campus, locale) })} campus={c.campus_id} name={c.name} position={c.title} onSaved={setData} />
        ))}
      </Stack>
    </SimpleGrid>
  );
}

/** من يوقّع وثائق المدرسة، أو وثائق طلاب فرع بعينه. فرع بلا موقّع يوقّع عنه موقّع المدرسة. */
function Signatory({ title: heading, campus, name: savedName, position, onSaved }: { title: string; campus: string | null; name: Settings['signatory_name']; position: Settings['signatory_title']; onSaved: (s: Settings) => void }) {
  const { t } = useTranslation();
  const [name, setName] = useState({ ar: savedName?.ar ?? '', en: savedName?.en ?? '' });
  const [title, setTitle] = useState({ ar: position?.ar ?? '', en: position?.en ?? '' });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const [saved, setSaved] = useState(false);
  const text = (v: { ar: string; en: string }) => ({ ar: v.ar.trim() || null, en: v.en.trim() || null });
  const run = async (call: () => Promise<Settings>, then?: () => void) => {
    setBusy(true);
    setError(undefined);
    setSaved(false);
    try {
      onSaved(await call());
      then?.();
      setSaved(!then);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const clear = () => {
    setName({ ar: '', en: '' });
    setTitle({ ar: '', en: '' });
  };
  return (
    <Card role="group" aria-label={heading}>
      <CardTitle>{heading}</CardTitle>
      <Stack p="lg">
        {campus && !savedName && (
          <Text fz="sm" c="dimmed">
            {t('docset.fallback')}
          </Text>
        )}
        <TextInput label={t('docset.nameAr')} value={name.ar} onChange={(e) => setName({ ...name, ar: e.currentTarget.value })} maxLength={100} dir="rtl" />
        <TextInput label={t('docset.nameEn')} value={name.en} onChange={(e) => setName({ ...name, en: e.currentTarget.value })} maxLength={100} dir="ltr" />
        <TextInput label={t('docset.titleAr')} value={title.ar} onChange={(e) => setTitle({ ...title, ar: e.currentTarget.value })} maxLength={100} dir="rtl" />
        <TextInput label={t('docset.titleEn')} value={title.en} onChange={(e) => setTitle({ ...title, en: e.currentTarget.value })} maxLength={100} dir="ltr" />
        <ErrorAlert error={error} />
        <Group>
          <Button loading={busy} disabled={!name.ar.trim() || !title.ar.trim()} onClick={() => void run(() => unwrap(staffApi.sis.PUT('/document-settings/signatory', { body: { name: text(name), title: text(title), campus_id: campus } })))}>
            {t('action.save')}
          </Button>
          {campus && savedName && (
            <Button variant="subtle" color="red" disabled={busy} onClick={() => void run(() => unwrap(staffApi.sis.DELETE('/document-settings/signatory/{campusId}', { params: { path: { campusId: campus } } })), clear)}>
              {t('docset.clear')}
            </Button>
          )}
          {saved && (
            <Text c="teal.8" role="status">
              {t('action.saved')}
            </Text>
          )}
        </Group>
      </Stack>
    </Card>
  );
}
