import { Alert, Badge, Button, Group, PasswordInput, Stack, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { Card, CardTitle, formatDate, isolate, PageHeader } from './ui';

/** ربط المدرسة بحسابها لدى ميسر. المفتاح يُكتب ولا يُقرأ: يعود منه آخره فقط. */
export function GatewaySettings() {
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/gateway')), []);
  const [saved, setSaved] = useState<SisModel<'GatewayStatus'>>();
  return <LoadState loaded={loaded}>{(first) => <Settings status={saved ?? first} justSaved={!!saved} onSaved={setSaved} />}</LoadState>;
}

function Settings({ status, justSaved, onSaved }: { status: SisModel<'GatewayStatus'>; justSaved: boolean; onSaved: (s: SisModel<'GatewayStatus'>) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [key, setKey] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onSaved(await unwrap(staffApi.sis.PUT('/fees/gateway', { body: { secret_key: key.trim() } })));
      setKey('');
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Stack gap="lg">
      <PageHeader
        title={t('gateway.title')}
        subtitle={t('gateway.subtitle')}
        actions={
          <Badge size="lg" radius="sm" variant="light" color={status.connected ? 'teal' : 'gray'}>
            {t(status.connected ? 'gateway.on' : 'gateway.off')}
          </Badge>
        }
      />
      {justSaved && (
        <Alert variant="light" color="teal" role="status">
          {t('action.saved')}
        </Alert>
      )}
      <Card>
        <CardTitle>{t('gateway.key')}</CardTitle>
        <Stack p="lg">
          <Text>{status.connected ? t('gateway.connected', { date: formatDate(status.connected_at, locale), hint: isolate(status.key_hint ?? '') }) : t('gateway.none')}</Text>
          <PasswordInput label={t('gateway.key')} description={t('gateway.keyHint')} dir="ltr" autoComplete="off" maw={480} value={key} onChange={(e) => setKey(e.currentTarget.value)} />
          <ErrorAlert error={error} />
          <Group>
            <Button loading={busy} disabled={!/^sk_\w{8,}/.test(key.trim())} onClick={save}>
              {t(status.connected ? 'gateway.replace' : 'gateway.connect')}
            </Button>
          </Group>
          <Text fz="sm" c="dimmed">
            {t('gateway.dedicated')}
          </Text>
        </Stack>
      </Card>
    </Stack>
  );
}
