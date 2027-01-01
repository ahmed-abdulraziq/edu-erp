import { Box, Button, Group, Stack, Text, Title } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { LanguageSwitch, useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { money } from '../money';
import { Card, CardTitle, formatDate, Ltr } from '../ui';
import { ExportCard } from './ExportCard';
import { PayModal, Row, SadadCopy, sadadText, unpaid, type Bill } from './shared';

/** ما يراه من يدخل ومدرسته موقوفة: مالك الحساب يدفع أو يأخذ بياناته، وغيره يعرف أن النظام غير متاح بلا سبب. */
export function SuspendedPage({ me, onSignOut }: { me: CoreModel<'MeResponse'>; onSignOut: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const owner = me.permissions.includes('core.billing.manage');
  const school = localized(me.profile?.school_name, locale);
  return (
    <Box mih="100vh" p={{ base: 'md', sm: 'xl' }}>
      <Stack maw={640} mx="auto" gap="lg">
        <Group justify="flex-end" gap="xs">
          <LanguageSwitch variant="subtle" />
          <Button variant="subtle" color="gray" size="sm" onClick={onSignOut}>
            {t('action.signOut')}
          </Button>
        </Group>
        {owner ? (
          <Owner school={school} />
        ) : (
          <div>
            <Title order={1} fz={tokens.font.size.h1}>
              {t('sub.closed.staff')}
            </Title>
            <Text mt="xs" c="dimmed">
              {t('sub.closed.staffHint')}
            </Text>
          </div>
        )}
      </Stack>
    </Box>
  );
}

function Owner({ school }: { school: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.core.GET('/subscription')), []);
  const [paying, setPaying] = useState<Bill>();
  return (
    <LoadState loaded={loaded}>
      {(view) => {
        const due = unpaid(view.invoices);
        const back = view.stage.reason === 'unpaid' && due.length > 0;
        const kept = view.stage.data_kept_until;
        return (
          <>
            <div>
              <Title order={1} fz={tokens.font.size.h1}>
                {t('sub.closed.title', { school })}
              </Title>
              <Text mt="xs" lh={1.7}>
                {t(view.covered_by ? 'sub.covered.stopped' : back ? 'sub.closed.pay' : 'sub.closed.ended')}
              </Text>
            </div>
            {back && (
              <Card>
                <CardTitle>{t('sub.closed.payTitle')}</CardTitle>
                <Stack p="lg" gap="md">
                  {due.map((bill) => (
                    <div key={bill.id}>
                      <Row label={<Ltr>{bill.number}</Ltr>} value={t('money.sar', { amount: money(bill.outstanding) })} strong />
                      {bill.sadad && <Row label={t('sadad.number')} value={sadadText(bill.sadad.number)} />}
                      <Group gap="sm" mt="sm">
                        {view.online_payment ? <Button onClick={() => setPaying(bill)}>{t('sub.pay.card')}</Button> : <Text fz="sm">{t('sub.pay.transfer')}</Text>}
                        {bill.sadad && <SadadCopy number={bill.sadad.number} />}
                      </Group>
                    </div>
                  ))}
                </Stack>
              </Card>
            )}
            <ExportCard
              title={t(back ? 'sub.closed.dataTitle' : 'sub.export.title')}
              hint={kept ? t('sub.closed.kept', { date: formatDate(kept, locale) }) : t('sub.closed.keptAfter', { date: formatDate(view.stage.until, locale) })}
            />
            <Text fz="xs" c="dimmed">
              {t('sub.closed.others')}
            </Text>
            {paying && <PayModal bill={paying} card={view.online_payment} onClose={() => setPaying(undefined)} />}
          </>
        );
      }}
    </LoadState>
  );
}
