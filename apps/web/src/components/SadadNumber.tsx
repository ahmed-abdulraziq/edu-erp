import { Button, Group, Stack, Text } from '@mantine/core';
import { useClipboard } from '@mantine/hooks';
import { useTranslation } from 'react-i18next';
import type { SisModel } from '../api/client';
import { localized } from '../i18n';
import { money } from '../pages/staff/money';
import { formatDate, Ltr } from '../pages/staff/ui';
import { tokens } from '../theme/tokens';
import { useLocale } from './locale';

type Bill = SisModel<'SadadBill'>;

export const billerOf = (bill: Bill) => [bill.biller_name, bill.biller_code].filter(Boolean).join(' · ');

/** الرقم مجموعات من أربعة ليُقرأ، ويُنسخ متصلًا كما يطلبه البنك. */
export function SadadNumber({ bill }: { bill: Bill }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const clipboard = useClipboard({ timeout: 2500 });
  const row = (label: string, value: string) => (
    <Group justify="space-between" wrap="nowrap" align="baseline">
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz="sm" fw={600} ta="end">
        {value}
      </Text>
    </Group>
  );
  return (
    <Stack gap="sm">
      <Text ta="center" py="md" fz={26} fw={700} style={{ background: tokens.color.surfaceMuted, borderRadius: tokens.radius.md, letterSpacing: 1 }} data-testid="sadad-number" aria-label={`${t('sadad.number')} ${bill.number}`}>
        <Ltr>{bill.number.replace(/(\d{4})(?=\d)/g, '$1 ')}</Ltr>
      </Text>
      <Button variant="default" onClick={() => clipboard.copy(bill.number)}>
        {t(clipboard.copied ? 'sadad.copied' : 'sadad.copy')}
      </Button>
      <div>
        {billerOf(bill) && row(t('sadad.biller'), billerOf(bill))}
        {row(t('sadad.amount'), t('money.sar', { amount: money(bill.amount) }))}
        {row(t('sadad.validUntil'), `${formatDate(bill.expires_on, locale)} · ${localized(bill.expires_on_hijri, locale)}`)}
      </div>
    </Stack>
  );
}
