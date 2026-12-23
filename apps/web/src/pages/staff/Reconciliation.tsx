import { Anchor, Badge, Button, Group, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { money, timeOf } from './money';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr } from './ui';

/** آخر مطابقة يومية وفروقها. لا زر تصحيح: الفرق خلل يُعرف سببه أولًا. */
export function Reconciliation() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/reconciliation')), []);
  const [run, setRun] = useState<SisModel<'ReconciliationRun'>>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const start = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setRun(await unwrap(staffApi.sis.POST('/fees/reconciliation')));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <LoadState loaded={loaded}>
      {(status) => {
        const last = run ?? status.last;
        return (
          <Card>
            <CardTitle
              actions={
                <Group gap="sm">
                  {last && (
                    <Badge variant="light" radius="sm" size="lg" color={last.difference_count === 0 ? 'teal' : 'red'} data-testid="recon-state">
                      {last.difference_count === 0 ? t('recon.clean') : t('recon.found', { count: String(last.difference_count) })}
                    </Badge>
                  )}
                  {can(me, 'sis.fees', 'sis.fees.manage') && (
                    <Button variant="default" size="compact-md" loading={busy} onClick={start}>
                      {t('recon.run')}
                    </Button>
                  )}
                </Group>
              }
            >
              {t('recon.title')}
            </CardTitle>
            <Stack p="lg" gap="xs">
              <ErrorAlert error={error} />
              {last ? (
                <Text c="dimmed" fz="sm">
                  {t('recon.summary', { date: formatDate(last.finished_at, locale), time: isolate(timeOf(last.finished_at)), guardians: String(last.guardians), documents: String(last.documents) })}
                  {last.gateway_payments !== null && ` · ${t('recon.gateway', { count: String(last.gateway_payments) })}`}
                </Text>
              ) : (
                <Text c="dimmed">{t('recon.never')}</Text>
              )}
              {last && last.differences.length > 0 && (
                <Table.ScrollContainer minWidth={640}>
                  <Table verticalSpacing="sm">
                    <Table.Thead>
                      <Table.Tr>
                        <Table.Th>{t('recon.kind')}</Table.Th>
                        <Table.Th>{t('recon.subject')}</Table.Th>
                        <Table.Th ta="end">{t('recon.expected')}</Table.Th>
                        <Table.Th ta="end">{t('recon.actual')}</Table.Th>
                      </Table.Tr>
                    </Table.Thead>
                    <Table.Tbody>
                      {last.differences.map((d) => (
                        <Table.Tr key={`${d.kind}-${d.subject}`}>
                          <Table.Td>{t(`recon.kind.${d.kind}`)}</Table.Td>
                          <Table.Td>
                            {d.kind === 'guardian_balance' || d.kind === 'credit_not_applied' ? (
                              <Anchor component={Link} to={`/collect?guardian=${d.subject}`} size="sm">
                                {t('recon.account')}
                              </Anchor>
                            ) : (
                              <Ltr>{d.kind === 'till_total' ? d.detail : d.subject}</Ltr>
                            )}
                          </Table.Td>
                          <Table.Td ta="end">{d.expected === null ? '—' : money(d.expected)}</Table.Td>
                          <Table.Td ta="end">{d.actual === null ? '—' : money(d.actual)}</Table.Td>
                        </Table.Tr>
                      ))}
                    </Table.Tbody>
                  </Table>
                </Table.ScrollContainer>
              )}
            </Stack>
          </Card>
        );
      }}
    </LoadState>
  );
}
