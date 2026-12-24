import { Alert, Anchor, Badge, Group, Pagination, Paper, SegmentedControl, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money, timeOf } from '../money';
import { ExcelButton } from '../reports/parts';
import { Card, CardTitle, formatDate, isolate, PageHeader } from '../ui';
import { SendingBadge } from './MessagesPage';
import { useAudienceText } from './shared';

type Report = SisModel<'MessageReport'>;
const stateColor: Record<string, string> = { read: 'teal', app: 'blue', sms: 'teal', missed: 'red', waiting: 'gray' };

/** من وصلته الرسالة: قرأها، أو في تطبيقه، أو رسالة نصية، أو لم تصله ولماذا. يتحدّث وحده ما دامت تُرسل. */
export function MessageReportPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { messageId = '' } = useParams();
  const audience = useAudienceText();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/messages/{messageId}', { params: { path: { messageId } } })), [messageId]);
  const { reload } = loaded;
  const running = !!loaded.data && !loaded.data.finished_at;
  useEffect(() => {
    if (!running) return undefined;
    const timer = setInterval(reload, 2000);
    return () => clearInterval(timer);
  }, [running, reload]);
  return (
    <LoadState loaded={loaded}>
      {(m) => (
        <>
          <Anchor component={Link} to="/messages" fz="sm">
            {t('messages.title')}
          </Anchor>
          <PageHeader
            title={m.title}
            subtitle={
              <>
                {[audience(m.audience), t('messages.by', { name: localized(m.created_by, locale), date: formatDate(m.created_at, locale), time: isolate(timeOf(m.created_at)) })].join(' · ')} <SendingBadge finished={!!m.finished_at} />
              </>
            }
            actions={m.finished_at && <ExcelButton name={`${t('messages.message')}-${m.created_at.slice(0, 10)}`} load={() => unwrap(staffApi.sis.GET('/messages/{messageId}/export', { params: { path: { messageId }, query: { locale } }, parseAs: 'blob' }))} />}
          />
          {running && <Alert variant="light" role="status">{t('messages.progress', { left: money(m.reach.waiting), total: money(m.recipients) })}</Alert>}
          <Reach m={m} />
          <Recipients m={m} version={m.finished_at ? 1 : m.reach.waiting} />
          <Card>
            <CardTitle>{t('messages.text')}</CardTitle>
            <Stack p="lg" gap="md">
              <Text style={{ whiteSpace: 'pre-wrap', overflowWrap: 'anywhere' }} dir="auto">
                {m.text}
              </Text>
              {m.text_en && (
                <Text style={{ whiteSpace: 'pre-wrap', overflowWrap: 'anywhere' }} dir="ltr">
                  <b>{m.title_en}</b>
                  {`\n${m.text_en}`}
                </Text>
              )}
            </Stack>
          </Card>
        </>
      )}
    </LoadState>
  );
}

function Reach({ m }: { m: Report }) {
  const { t } = useTranslation();
  const stat = (key: 'read' | 'app' | 'sms' | 'missed', note?: string) => (
    <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }} data-testid={`reach-${key}`}>
      <Text fz={tokens.font.size.stat} fw={700} lh={1.2}>
        {money(m.reach[key])}
      </Text>
      <Text>{t(`messages.reach.${key}`)}</Text>
      {note && (
        <Text fz="sm" c="dimmed">
          {note}
        </Text>
      )}
    </Paper>
  );
  return (
    <SimpleGrid cols={{ base: 2, md: 4 }}>
      {stat('read', m.recipients > 0 ? t('messages.reach.percent', { percent: isolate(`${Math.round((m.reach.read / m.recipients) * 100)}%`), total: money(m.recipients) }) : undefined)}
      {stat('app')}
      {stat('sms', m.sms_parts > 0 ? t('messages.reach.parts', { count: money(m.sms_parts) }) : undefined)}
      {stat('missed', m.reach.missed > 0 ? t('messages.reach.check') : undefined)}
    </SimpleGrid>
  );
}

function Recipients({ m, version }: { m: Report; version: number }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [state, setState] = useState('all');
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 300);
  const [page, setPage] = useState(1);
  const loaded = useLoad(
    () => unwrap(staffApi.sis.GET('/messages/{messageId}/recipients', { params: { path: { messageId: m.id }, query: { state: state === 'all' ? undefined : state, q: q || undefined, page } } })),
    [m.id, state, q, page, version],
  );
  return (
    <Card>
      <Group p="md" justify="space-between">
        <SegmentedControl
          value={state}
          onChange={(v) => {
            setState(v);
            setPage(1);
          }}
          data={[{ value: 'all', label: t('messages.filter.all') }, ...(['missed', 'app', 'sms', 'read'] as const).map((k) => ({ value: k, label: t(`messages.filter.${k}`, { count: money(m.reach[k]) }) }))]}
        />
        <TextInput
          placeholder={t('messages.searchRecipient')}
          aria-label={t('messages.searchRecipient')}
          value={text}
          onChange={(e) => {
            setText(e.currentTarget.value);
            setPage(1);
          }}
        />
      </Group>
      <LoadState loaded={loaded}>
        {(list) =>
          list.items.length === 0 ? (
            <Text c="dimmed" p="lg">
              {t('messages.noneRecipient')}
            </Text>
          ) : (
            <>
              <Table.ScrollContainer minWidth={680}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead>
                    <Table.Tr>
                      <Table.Th>{t('messages.guardian')}</Table.Th>
                      <Table.Th>{t('messages.state')}</Table.Th>
                      <Table.Th>{t('messages.when')}</Table.Th>
                      <Table.Th>{t('messages.noteTitle')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {list.items.map((r) => (
                      <Table.Tr key={r.profile_id}>
                        <Table.Td>
                          <Text fw={600}>{localized(r.name, locale)}</Text>
                          <Text fz="xs" c="dimmed">
                            {r.students.map((s) => localized(s, locale)).join(t('messages.comma'))}
                          </Text>
                        </Table.Td>
                        <Table.Td>
                          <Badge variant="light" radius="sm" color={stateColor[r.state]}>
                            {t(`messages.recipient.${r.state}`)}
                          </Badge>
                        </Table.Td>
                        <Table.Td>{r.at ? `${formatDate(r.at, locale)} ${isolate(timeOf(r.at))}` : '—'}</Table.Td>
                        <Table.Td>{r.note && t(`messages.why.${r.note}`)}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
              {list.total > list.page_size && (
                <Group p="md" justify="center">
                  <Pagination value={page} onChange={setPage} total={Math.ceil(list.total / list.page_size)} />
                </Group>
              )}
            </>
          )
        }
      </LoadState>
    </Card>
  );
}
