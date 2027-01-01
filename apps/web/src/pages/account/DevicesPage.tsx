import { Badge, Button, Group, Modal, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { unwrap, type Api, type CoreModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { timeOf } from '../staff/money';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../staff/ui';

type Session = CoreModel<'SessionItem'>;

/** الأجهزة التي دخلت بحسابي، وإخراج أي منها. الصفحة نفسها في بوابة الموظفين ولوحة التشغيل وبوابة الطالب. */
export function DevicesPage({ api }: { api: Api }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(api.core.GET('/me/sessions')), [api]);
  const [ending, setEnding] = useState<Session | 'others'>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);

  const nameOf = (s: Session) => {
    const system = s.system ?? t('devices.unknown');
    return s.browser ? t('devices.browserOn', { browser: s.browser, system }) : system;
  };
  const when = (iso: string) => `${formatDate(iso, locale)} ${timeOf(iso)}`;
  const end = async () => {
    setBusy(true);
    setError(undefined);
    try {
      if (ending === 'others') await unwrap(api.core.POST('/me/sessions/end-others'));
      else await unwrap(api.core.POST('/me/sessions/{sessionId}/end', { params: { path: { sessionId: ending!.id } } }));
      setEnding(undefined);
      loaded.reload();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <PageHeader title={t('devices.title')} subtitle={t('devices.subtitle')} />
      <LoadState loaded={loaded}>
        {(list) => (
          <Card>
            <CardTitle
              actions={
                list.some((s) => !s.current) && (
                  <Button size="sm" variant="default" onClick={() => setEnding('others')}>
                    {t('devices.endOthers')}
                  </Button>
                )
              }
            >
              {t('devices.open')}
            </CardTitle>
            <Text fz="sm" c="dimmed" px="lg" py="sm">
              {t('devices.note')}
            </Text>
            <Table.ScrollContainer minWidth={620}>
              <Table verticalSpacing="sm" horizontalSpacing="lg">
                <Table.Thead bg={tokens.color.surfaceMuted}>
                  <Table.Tr>
                    <Table.Th>{t('devices.device')}</Table.Th>
                    <Table.Th>{t('devices.signedIn')}</Table.Th>
                    <Table.Th>{t('devices.lastSeen')}</Table.Th>
                    <Table.Th>{t('devices.address')}</Table.Th>
                    <Table.Th />
                  </Table.Tr>
                </Table.Thead>
                <Table.Tbody>
                  {list.map((s) => (
                    <Table.Tr key={s.id} data-testid={s.current ? 'this-device' : 'other-device'}>
                      <Table.Td>
                        <Text fz="sm">{nameOf(s)}</Text>
                        <Text fz="xs" c="dimmed">
                          {[t(`devices.app.${s.app}`, { defaultValue: s.app }), s.school && localized(s.school, locale)].filter(Boolean).join(' · ')}
                        </Text>
                      </Table.Td>
                      <Table.Td>{when(s.signed_in_at)}</Table.Td>
                      <Table.Td>{s.current ? t('devices.now') : when(s.last_seen_at)}</Table.Td>
                      <Table.Td>{s.ip_address ? <Ltr>{s.ip_address}</Ltr> : '—'}</Table.Td>
                      <Table.Td ta="end">
                        {s.current ? (
                          <Badge variant="light" color="teal" radius="sm" tt="none">
                            {t('devices.this')}
                          </Badge>
                        ) : (
                          <Button size="compact-sm" variant="subtle" color="red" onClick={() => setEnding(s)}>
                            {t('devices.end')}
                          </Button>
                        )}
                      </Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </Table.ScrollContainer>
          </Card>
        )}
      </LoadState>
      <Card p="lg">
        <Group justify="space-between" wrap="wrap" gap="md">
          <div>
            <Text fw={700}>{t('devices.strange')}</Text>
            <Text fz="sm" c="dimmed" mt={4}>
              {t(api.app === 'student' ? 'devices.strangeStudent' : 'devices.strangeNote')}
            </Text>
          </div>
          {api.app !== 'student' && (
            <Button component={Link} to="/forgot-password" variant="default">
              {t('devices.changePassword')}
            </Button>
          )}
        </Group>
      </Card>
      <Modal opened={!!ending} onClose={() => setEnding(undefined)} title={ending === 'others' ? t('devices.endOthersAsk') : ending && t('devices.endAsk', { device: nameOf(ending) })}>
        <Stack>
          <Text fz="sm">{t('devices.note')}</Text>
          <ErrorAlert error={error} />
          <Button color="red" loading={busy} onClick={end}>
            {t(ending === 'others' ? 'devices.endOthers' : 'devices.end')}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}
