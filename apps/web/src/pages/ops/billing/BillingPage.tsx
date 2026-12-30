import { Alert, Badge, Group, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { opsApi, unwrap, type CoreModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../../staff/money';
import { StageBadge } from '../../staff/subscription/shared';
import { Card, CardTitle, formatDate, PageHeader } from '../../staff/ui';
import { PartyForm } from './PartyForm';

/** كل الاشتراكات، وما يحتاج فعلًا منا أولًا: ما رفضته الهيئة، ثم المتأخر. */
export function BillingPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const rows = useLoad(() => unwrap(opsApi.core.GET('/ops/subscriptions')), []);
  return (
    <>
      <PageHeader title={t('ops.billing.title')} subtitle={t('ops.billing.subtitle')} />
      <Seller />
      <Card>
        <LoadState loaded={rows}>
          {(all) => (
            <Table.ScrollContainer minWidth={820}>
              <Table verticalSpacing="sm" horizontalSpacing="md" data-testid="subscriptions">
                <Table.Thead bg={tokens.color.surfaceMuted}>
                  <Table.Tr>
                    <Table.Th>{t('ops.col.school')}</Table.Th>
                    <Table.Th>{t('ops.create.plan')}</Table.Th>
                    <Table.Th>{t('ops.billing.stage')}</Table.Th>
                    <Table.Th>{t('ops.billing.until')}</Table.Th>
                    <Table.Th>{t('ops.billing.overdue')}</Table.Th>
                    <Table.Th>{t('ops.billing.needs')}</Table.Th>
                  </Table.Tr>
                </Table.Thead>
                <Table.Tbody>
                  {all.map((s) => (
                    <Table.Tr key={s.tenant_id}>
                      <Table.Th scope="row" fw={600}>
                        <Link to={s.schools ? `/ops/groups/${s.tenant_id}` : `/ops/schools/${s.tenant_id}`} style={{ color: tokens.color.primary, textDecoration: 'none' }}>
                          {localized(s.school, locale)}
                        </Link>
                        {!!s.schools && (
                          <Text fz="xs" c="dimmed">
                            {t('ops.group.count', { count: String(s.schools) })}
                          </Text>
                        )}
                      </Table.Th>
                      <Table.Td>
                        {localized(s.plan_name, locale)}
                        <Text fz="xs" c="dimmed">
                          {t('ops.billing.students', { count: s.students.toLocaleString('en-US') })}
                        </Text>
                      </Table.Td>
                      <Table.Td>
                        <StageBadge state={s.state} />
                      </Table.Td>
                      <Table.Td>{formatDate(s.period_end, locale)}</Table.Td>
                      <Table.Td c={s.overdue > 0 ? 'red.8' : undefined} fw={s.overdue > 0 ? 700 : undefined}>
                        {money(s.overdue)}
                      </Table.Td>
                      <Table.Td>
                        <Needs row={s} />
                      </Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </Table.ScrollContainer>
          )}
        </LoadState>
      </Card>
    </>
  );
}

function Needs({ row }: { row: CoreModel<'SubscriptionRow'> }) {
  const { t } = useTranslation();
  const needs: [string, string][] = [];
  if (row.rejected) needs.push(['red', 'rejected']);
  if (row.refundable) needs.push(['orange', 'refund']);
  if (row.deletion && row.deletion !== 'done') needs.push(['yellow', row.deletion === 'requested' ? 'deletion' : 'deleting']);
  if (row.retention_over && !row.deletion) needs.push(['yellow', 'retentionOver']);
  if (row.hold_until) needs.push(['blue', 'held']);
  return (
    <Group gap={6}>
      {needs.map(([color, key]) => (
        <Badge key={key} variant="light" color={color} radius="sm" tt="none" miw="max-content">
          {t(`ops.needs.${key}`)}
        </Badge>
      ))}
    </Group>
  );
}

/** تسجيلنا نحن لدى الهيئة: بلا تسجيل لا عقد ولا فاتورة. */
function Seller() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(opsApi.core.GET('/ops/billing/seller')), []);
  const [saved, setSaved] = useState<CoreModel<'SellerStatus'>>();
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const status = saved ?? first;
        if (!status.registered)
          return (
            <Card>
              <CardTitle>{t('ops.seller.title')}</CardTitle>
              <Stack p="lg">
                <Alert variant="light" color="orange">
                  {t('ops.seller.none')}
                </Alert>
                <PartyForm party={status.seller} otp action={t('ops.seller.register')} onSubmit={async (seller, otp) => setSaved(await unwrap(opsApi.core.PUT('/ops/billing/seller', { body: { seller, otp } })))} />
              </Stack>
            </Card>
          );
        return (
          <Text fz="sm" c="dimmed" data-testid="seller">
            {t('ops.seller.ok', { name: status.seller?.name ?? '', environment: t(`ops.seller.env.${status.environment}`, { defaultValue: status.environment ?? '' }), date: formatDate(status.certificate_ends_at, locale) })}
          </Text>
        );
      }}
    </LoadState>
  );
}
