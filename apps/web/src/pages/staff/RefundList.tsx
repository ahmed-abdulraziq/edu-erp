import { Badge, Button, Pagination, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { printVoucher } from './methods';
import { money, timeOf } from './money';
import { Card, formatDate, isolate, Ltr } from './ui';

const pageSize = 50;
const colors: Record<string, string> = { succeeded: 'teal', pending: 'yellow', failed: 'red' };

/** سندات الصرف كلها، ومنها ما ينتظر البوابة وما رفضته. */
export function RefundList() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 250);
  const [page, setPage] = useState(1);
  useEffect(() => setPage(1), [q]);
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/refunds', { params: { query: { q: q || undefined, page, page_size: pageSize } } })), [q, page]);
  return (
    <Stack>
      <TextInput type="search" label={t('refund.list.search')} value={text} onChange={(e) => setText(e.currentTarget.value)} maw={420} />
      <LoadState loaded={loaded}>
        {(data) => (
          <>
            <Text c="dimmed">{t('refund.list.totals', { count: String(data.total), amount: money(data.total_amount) })}</Text>
            <Card>
              {data.items.length === 0 ? (
                <Text p="lg" c="dimmed">
                  {t('refund.list.empty')}
                </Text>
              ) : (
                <Table.ScrollContainer minWidth={820}>
                  <Table verticalSpacing="sm" horizontalSpacing="lg">
                    <Table.Thead>
                      <Table.Tr>
                        <Table.Th>{t('refund.voucher')}</Table.Th>
                        <Table.Th>{t('invoices.guardian')}</Table.Th>
                        <Table.Th>{t('collect.method')}</Table.Th>
                        <Table.Th ta="end">{t('collect.amount')}</Table.Th>
                        <Table.Th>{t('payments.time')}</Table.Th>
                        <Table.Th />
                      </Table.Tr>
                    </Table.Thead>
                    <Table.Tbody>
                      {data.items.map((r) => (
                        <Table.Tr key={r.id}>
                          <Table.Td>
                            <Text fw={600}>
                              <Ltr>{r.number}</Ltr>
                            </Text>
                            <Text fz="xs" c="dimmed">
                              {t('refund.list.of', { number: isolate(r.receipt_number) })}
                            </Text>
                          </Table.Td>
                          <Table.Td>
                            {localized(r.guardian, locale)}
                            <Text fz="xs" c="dimmed">
                              {r.reason}
                            </Text>
                          </Table.Td>
                          <Table.Td>
                            {t(`refund.way.${r.way}`)}
                            {r.reference && (
                              <Text fz="xs" c="dimmed">
                                <Ltr>{r.reference}</Ltr>
                              </Text>
                            )}
                          </Table.Td>
                          <Table.Td ta="end" fw={600}>
                            {money(r.amount)}
                          </Table.Td>
                          <Table.Td>
                            {formatDate(r.requested_at, locale)} {isolate(timeOf(r.requested_at))}
                          </Table.Td>
                          <Table.Td ta="end">
                            {r.status === 'succeeded' ? (
                              <Button variant="subtle" size="compact-sm" aria-label={t('refund.printLabel', { number: r.number })} onClick={() => printVoucher(r)}>
                                {t('collect.print')}
                              </Button>
                            ) : (
                              <Badge variant="light" radius="sm" color={colors[r.status]} title={r.error ?? undefined}>
                                {t(`refund.status.${r.status}`)}
                              </Badge>
                            )}
                          </Table.Td>
                        </Table.Tr>
                      ))}
                    </Table.Tbody>
                  </Table>
                </Table.ScrollContainer>
              )}
            </Card>
            {data.total > pageSize && <Pagination total={Math.ceil(data.total / pageSize)} value={page} onChange={setPage} />}
          </>
        )}
      </LoadState>
    </Stack>
  );
}
