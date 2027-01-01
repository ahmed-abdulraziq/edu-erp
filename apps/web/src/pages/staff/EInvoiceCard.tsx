import { Alert, Group, Stack, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import type { SisModel } from '../../api/client';
import { useLocale } from '../../components/locale';
import { money } from './money';
import { Card, CardTitle } from './ui';

/** «قبل 4 دقائق» بلغة الواجهة، بأكبر وحدة تناسب المدة. */
function ago(iso: string, locale: 'ar' | 'en') {
  const minutes = Math.max(0, Math.round((Date.now() - Date.parse(iso)) / 60_000));
  const [value, unit] = minutes < 60 ? ([minutes, 'minute'] as const) : minutes < 1440 ? ([Math.round(minutes / 60), 'hour'] as const) : ([Math.round(minutes / 1440), 'day'] as const);
  return new Intl.RelativeTimeFormat(`${locale}-u-nu-latn`, { numeric: 'auto' }).format(-value, unit);
}

/** حال الإبلاغ إلى الهيئة: ما أُبلغ هذا الشهر وما ينتظر وما رُفض، وهل الربط يعمل. */
export function EInvoiceCard({ status }: { status: SisModel<'EInvoiceStatus'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const line = (label: string, value: number, alarming = false) => (
    <Group justify="space-between">
      <Text fz="sm">{label}</Text>
      <Text fw={700} c={alarming && value > 0 ? 'red' : undefined}>
        {money(value)}
      </Text>
    </Group>
  );
  return (
    <Card aria-label={t('einvoice.title')} role="region">
      <CardTitle>{t('einvoice.title')}</CardTitle>
      <Stack gap="xs" p="lg">
        {line(t('home.einvoice.month'), status.reported_this_month)}
        {line(t('home.einvoice.pending'), status.pending_count)}
        {line(t('home.einvoice.rejected'), status.rejected_count, true)}
        {status.overdue_count > 0 && (
          <Alert color="red" variant="light" p="xs">
            {t('home.einvoice.late', { count: String(status.overdue_count) })}
          </Alert>
        )}
        <Text fz="xs" c="dimmed">
          {status.last_reported_at ? t('home.einvoice.last', { when: ago(status.last_reported_at, locale) }) : t('home.einvoice.never')} ·{' '}
          {status.problem ? t(`einvoice.problem.${status.problem}`) : t('home.einvoice.works')}
        </Text>
      </Stack>
    </Card>
  );
}
