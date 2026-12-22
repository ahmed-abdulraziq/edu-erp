import { Group, Paper, Stack, Text, Title } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { tokens } from '../../theme/tokens';

export function FeesPage() {
  const { t } = useTranslation();
  const settings = useLoad(() => unwrap(staffApi.sis.GET('/fees/settings')), []);
  const row = (label: string, value: string) => (
    <Group justify="space-between" py="xs" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
      <Text c="dimmed">{label}</Text>
      <Text fw={600}>{value}</Text>
    </Group>
  );
  return (
    <>
      <Title order={1} fz={tokens.font.size.h1}>
        {t('staff.fees.title')}
      </Title>
      <Paper withBorder radius="lg" p="lg" maw={560} style={{ borderColor: tokens.color.border }}>
        <LoadState loaded={settings}>
          {(s) =>
            s.configured ? (
              <Stack gap={0}>
                {row(t('staff.fees.currency'), s.currency ?? '')}
                {row(t('staff.fees.cap'), `${s.discount_cap_percent ?? ''}%`)}
                {row(t('staff.fees.lead'), t('staff.fees.leadDays', { days: String(s.invoice_lead_days ?? '') }))}
              </Stack>
            ) : (
              <Text c="dimmed">{t('staff.home.feesPending')}</Text>
            )
          }
        </LoadState>
      </Paper>
    </>
  );
}
