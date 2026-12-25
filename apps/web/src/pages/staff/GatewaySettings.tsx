import { Alert, Badge, Button, Group, PasswordInput, Stack, Switch, Text } from '@mantine/core';
import { useEffect, useState } from 'react';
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

const askEvery = 2000;
const askTimes = 5;

function Settings({ status, justSaved, onSaved }: { status: SisModel<'GatewayStatus'>; justSaved: boolean; onSaved: (s: SisModel<'GatewayStatus'>) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [key, setKey] = useState('');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState<'key' | 'sadad'>('key');
  const run = async (card: 'key' | 'sadad', call: () => Promise<SisModel<'GatewayStatus'>>) => {
    setBusy(true);
    setError(undefined);
    setFailed(card);
    try {
      onSaved(await call());
      setKey('');
      setAsked(0);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  // تأكيد البوابة لإشعاراتها يصل بعد الربط بلحظات: نسأل قليلًا قبل أن ننبّه
  const [asked, setAsked] = useState(0);
  const unconfirmed = status.connected && !status.notified;
  useEffect(() => {
    if (!unconfirmed || asked >= askTimes || busy) return;
    const timer = setTimeout(async () => {
      const { data } = await staffApi.sis.GET('/fees/gateway').catch(() => ({ data: undefined }));
      setAsked((n) => n + 1);
      if (data?.notified) onSaved(data);
    }, askEvery);
    return () => clearTimeout(timer);
  }, [unconfirmed, asked, busy, onSaved]);
  const save = () => run('key', () => unwrap(staffApi.sis.PUT('/fees/gateway', { body: { secret_key: key.trim() } })));
  const sadad = (enabled: boolean) => run('sadad', () => unwrap(staffApi.sis.PUT('/fees/gateway/sadad', { body: { enabled } })));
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
      {status.trial && (
        <Alert variant="light" color="blue">
          {t('gateway.trial')}
        </Alert>
      )}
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
          <ErrorAlert error={failed === 'key' && error} />
          <Group>
            <Button loading={busy} disabled={!/^sk_\w{8,}/.test(key.trim())} onClick={save}>
              {t(status.connected ? 'gateway.replace' : 'gateway.connect')}
            </Button>
          </Group>
          <Text fz="sm" c="dimmed">
            {t('gateway.dedicated')}
          </Text>
          {status.connected && (status.notified || asked >= askTimes) && (
            <Text fz="sm" c={status.notified ? 'dimmed' : 'orange.8'}>
              {t(status.notified ? 'gateway.notified' : 'gateway.notNotified')}
            </Text>
          )}
        </Stack>
      </Card>
      {status.connected && (
        <Card>
          <CardTitle>{t('gateway.sadad')}</CardTitle>
          <Stack p="lg">
            <Switch label={t('gateway.sadad.switch')} description={t('gateway.sadad.hint')} checked={status.sadad_enabled} disabled={busy} onChange={(e) => sadad(e.currentTarget.checked)} />
            <Text fz="sm" c="dimmed">
              {t('gateway.sadad.refund')}
            </Text>
            <ErrorAlert error={failed === 'sadad' && error} />
          </Stack>
        </Card>
      )}
    </Stack>
  );
}
