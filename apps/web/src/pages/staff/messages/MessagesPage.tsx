import { Anchor, Badge, Button, Group, Pagination, Progress, SegmentedControl, Stack, Table, Text } from '@mantine/core';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { tokens } from '../../../theme/tokens';
import { money, timeOf } from '../money';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate, PageHeader } from '../ui';
import { Announcements } from './Announcements';
import { canSendMessages, useAudienceText } from './shared';

/** التواصل: رسائل المدرسة وإعلاناتها، ورصيدها من الرسائل النصية. */
export function MessagesPage() {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const tab = params.get('tab') === 'announcements' ? 'announcements' : 'messages';
  const [adding, setAdding] = useState(false);
  const sender = canSendMessages(useMe());
  return (
    <>
      <PageHeader
        title={t('messages.title')}
        subtitle={t('messages.subtitle')}
        actions={
          sender &&
          (tab === 'messages' ? (
            <Button component={Link} to="/messages/new">
              {t('messages.new')}
            </Button>
          ) : (
            <Button onClick={() => setAdding(true)}>{t('announce.new')}</Button>
          ))
        }
      />
      <Group>
        <SegmentedControl
          value={tab}
          onChange={(v) => {
            setAdding(false);
            setParams(v === 'announcements' ? { tab: v } : {}, { replace: true });
          }}
          data={[
            { value: 'messages', label: t('messages.tab') },
            { value: 'announcements', label: t('announce.tab') },
          ]}
        />
      </Group>
      {tab === 'messages' ? <Messages /> : <Announcements adding={adding} onAdding={setAdding} />}
    </>
  );
}

/** المستعمل من رسائل الاشتراك النصية. خطة بلا رسائل: لا بطاقة. */
function Allowance() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/messages/allowance')), []);
  return (
    <LoadState loaded={loaded}>
      {(sms) => {
        if (!sms) return null;
        const over = sms.included === null ? 0 : Math.max(0, sms.used - sms.included);
        return (
          <Card p="lg">
            <Stack gap="xs">
              <Group justify="space-between">
                <Text fw={700} fz={tokens.font.size.h3} component="h2" m={0}>
                  {t('messages.allowance')}
                </Text>
                <Text data-testid="sms-used">{sms.included === null ? money(sms.used) : t('messages.of', { n: money(sms.used), total: money(sms.included) })}</Text>
              </Group>
              {sms.included !== null && <Progress value={sms.included === 0 ? 100 : Math.min(100, (sms.used / sms.included) * 100)} color={over > 0 ? 'orange' : undefined} size="md" aria-label={t('messages.allowance')} />}
              <Text fz="sm" c="dimmed">
                {[
                  t('messages.allowanceNote'),
                  sms.overage_price !== null && t('messages.overage', { price: money(sms.overage_price) }),
                  over > 0 && t('messages.over', { count: money(over), cost: money(over * (sms.overage_price ?? 0)) }),
                  t('messages.periodEnd', { date: formatDate(sms.period_end, locale) }),
                ]
                  .filter(Boolean)
                  .join(' ')}
              </Text>
            </Stack>
          </Card>
        );
      }}
    </LoadState>
  );
}

export function SendingBadge({ finished }: { finished: boolean }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={finished ? 'teal' : 'blue'}>
      {t(finished ? 'messages.sent' : 'messages.sending')}
    </Badge>
  );
}

function Messages() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const audience = useAudienceText();
  const [page, setPage] = useState(1);
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/messages', { params: { query: { page } } })), [page]);
  const running = loaded.data?.items.some((m) => !m.finished_at);
  const { reload } = loaded;
  useEffect(() => {
    if (!running) return undefined;
    const timer = setInterval(reload, 3000);
    return () => clearInterval(timer);
  }, [running, reload]);
  return (
    <>
      <Allowance />
      <LoadState loaded={loaded}>
        {(list) => (
          <Card>
            <CardTitle>{t('messages.latest')}</CardTitle>
            {list.items.length === 0 ? (
              <Text c="dimmed" p="lg">
                {t('messages.none')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={680}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead>
                    <Table.Tr>
                      <Table.Th>{t('messages.message')}</Table.Th>
                      <Table.Th>{t('messages.sentAt')}</Table.Th>
                      <Table.Th>{t('messages.state')}</Table.Th>
                      <Table.Th ta="end">{t('messages.reached')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {list.items.map((m) => (
                      <Table.Tr key={m.id}>
                        <Table.Td>
                          <Anchor component={Link} to={`/messages/${m.id}`} fw={600}>
                            <bdi>{m.title}</bdi>
                          </Anchor>
                          <Text fz="xs" c="dimmed">
                            {audience(m.audience)}
                          </Text>
                        </Table.Td>
                        <Table.Td>
                          {formatDate(m.created_at, locale)} {isolate(timeOf(m.created_at))}
                        </Table.Td>
                        <Table.Td>
                          <SendingBadge finished={!!m.finished_at} />
                        </Table.Td>
                        <Table.Td ta="end">{t('messages.of', { n: money(m.reached), total: money(m.recipients) })}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )}
            {list.total > list.page_size && (
              <Group p="md" justify="center">
                <Pagination value={page} onChange={setPage} total={Math.ceil(list.total / list.page_size)} />
              </Group>
            )}
          </Card>
        )}
      </LoadState>
    </>
  );
}
