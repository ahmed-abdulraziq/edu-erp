import { Anchor, Button, SegmentedControl, SimpleGrid, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { Figure } from '../reports/parts';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../ui';
import { RecordRequest } from './RecordRequest';
import { aboutText, daysLeft, inDays, kindText, RequestBadge } from './shared';

/** ما طلبه أولياء الأمور والطلاب من بياناتهم، بأقربها موعدًا. */
export function DataRequestsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const [closed, setClosed] = useState(false);
  const [recording, setRecording] = useState(false);
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/data-requests', { params: { query: { closed } } })), [closed]);
  return (
    <>
      <PageHeader title={t('data.title')} subtitle={t('data.subtitle')} actions={<Button onClick={() => setRecording(true)}>{t('data.record')}</Button>} />
      <LoadState loaded={loaded}>
        {(list) => (
          <>
            <SimpleGrid cols={{ base: 1, xs: 3 }} spacing="sm">
              <Figure
                label={t('data.open')}
                value={list.open}
                note={list.nearest_due && (daysLeft(list.nearest_due) < 0 ? t('data.nearestLate') : t('data.nearest', { when: inDays(daysLeft(list.nearest_due), locale) }))}
                testId="data-open"
              />
              <Figure label={t('data.doneThisYear')} value={list.done_this_year} note={list.average_days != null && t('data.average', { days: String(list.average_days) })} testId="data-done" />
              <Figure label={t('data.late')} value={list.late} testId="data-late" />
            </SimpleGrid>
            <Card>
              <CardTitle
                actions={
                  <SegmentedControl
                    aria-label={t('data.show')}
                    value={closed ? 'closed' : 'open'}
                    onChange={(v) => setClosed(v === 'closed')}
                    data={[{ value: 'open', label: t('data.open') }, { value: 'closed', label: t('data.closed') }]}
                  />
                }
              >
                {closed ? t('data.closed') : t('data.open')}
              </CardTitle>
              {list.items.length === 0 ? (
                <Text p="lg" c="dimmed">
                  {t(closed ? 'data.noneClosed' : 'data.noneOpen')}
                </Text>
              ) : (
                <Table.ScrollContainer minWidth={760}>
                  <Table verticalSpacing="sm" horizontalSpacing="lg">
                    <Table.Thead>
                      <Table.Tr>
                        {['number', 'kindTitle', 'about', 'requester', 'received'].map((h) => (
                          <Table.Th key={h}>{t(`data.${h}`)}</Table.Th>
                        ))}
                        <Table.Th>{t(closed ? 'data.outcome' : 'data.due')}</Table.Th>
                      </Table.Tr>
                    </Table.Thead>
                    <Table.Tbody>
                      {list.items.map((r) => (
                        <Table.Tr key={r.id}>
                          <Table.Td>
                            <Anchor component={Link} to={`/data-requests/${r.id}`} underline="always">
                              <Ltr>{r.number}</Ltr>
                            </Anchor>
                          </Table.Td>
                          <Table.Td>{kindText(t, r)}</Table.Td>
                          <Table.Td>{aboutText(t, r, locale)}</Table.Td>
                          <Table.Td>{r.requester ? localized(r.requester, locale) : t('data.gone')}</Table.Td>
                          <Table.Td>{t(`data.receivedBy.${r.source}`, { date: formatDate(r.received_on, locale) })}</Table.Td>
                          <Table.Td>
                            <RequestBadge request={r} />
                          </Table.Td>
                        </Table.Tr>
                      ))}
                    </Table.Tbody>
                  </Table>
                </Table.ScrollContainer>
              )}
            </Card>
          </>
        )}
      </LoadState>
      {recording && <RecordRequest onClose={() => setRecording(false)} onDone={(id) => navigate(`/data-requests/${id}`)} />}
    </>
  );
}
