import { Alert, Button, Group, Stack, Text } from '@mantine/core';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openLink } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { timeOf } from '../money';
import { Card, CardTitle, formatDate, isolate } from '../ui';
import { Row } from './shared';

const sizeOf = (bytes: number) => (bytes >= 1_048_576 ? `${(bytes / 1_048_576).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1024))} KB`);
const askEvery = 3000;

/** ملف المدرسة الكامل: يُجهَّز في الخلفية، ويُنزَّل بروابط مؤقتة، جزءًا جزءًا إن كبر. */
export function ExportCard({ title, hint, note }: { title: string; hint?: string; note?: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const exports = useLoad(() => unwrap(staffApi.sis.GET('/data/exports')), []);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const last = exports.data?.[0];
  const waiting = last?.status === 'waiting';
  const { reload } = exports;
  useEffect(() => {
    if (!waiting) return;
    const timer = setInterval(reload, askEvery);
    return () => clearInterval(timer);
  }, [waiting, reload]);

  const run = async (work: () => Promise<unknown>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const start = () => run(async () => {
    await unwrap(staffApi.sis.POST('/data/exports'));
    reload();
  });
  const open = (id: string, part: number) => run(() => openLink(unwrap(staffApi.sis.POST('/data/exports/{id}/parts/{part}/link', { params: { path: { id, part } } }))));

  return (
    <Card>
      <CardTitle>{title}</CardTitle>
      <Stack p="lg" gap="sm">
        {hint && (
          <Text fz="sm" c="dimmed" lh={1.7}>
            {hint}
          </Text>
        )}
        <LoadState loaded={exports}>
          {() => (
            <>
              {last && (
                <Row
                  label={t('sub.export.last')}
                  value={`${formatDate(last.requested_at, locale)} · ${timeOf(last.requested_at)}${last.status === 'done' ? ` · ${isolate(sizeOf(last.parts.reduce((sum, p) => sum + p.size, 0)))}` : ''}`}
                />
              )}
              {waiting && (
                <Alert variant="light" role="status">
                  {t('sub.export.waiting')}
                </Alert>
              )}
              {last?.status === 'failed' && (
                <Alert variant="light" color="red" role="alert">
                  {t('sub.export.failed')}
                </Alert>
              )}
              <ErrorAlert error={error} />
              <Group gap="sm">
                {last?.status === 'done' &&
                  last.parts.map((p) => (
                    <Button key={p.part} disabled={busy} onClick={() => open(last.id, p.part)}>
                      {last.parts.length === 1 ? t('sub.export.download') : t('sub.export.part', { n: String(p.part), of: String(last.parts.length) })}
                    </Button>
                  ))}
                <Button variant="default" loading={busy || waiting} onClick={start}>
                  {t(last ? 'sub.export.again' : 'sub.export.start')}
                </Button>
              </Group>
              {last?.status === 'done' && last.expires_at && (
                <Text fz="xs" c="dimmed">
                  {t('sub.export.until', { date: formatDate(last.expires_at, locale) })}
                </Text>
              )}
              {note && (
                <Text fz="xs" c="dimmed">
                  {note}
                </Text>
              )}
            </>
          )}
        </LoadState>
      </Stack>
    </Card>
  );
}
