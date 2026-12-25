import { Button, Stack, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap } from '../../api/client';
import { useLoad } from '../../components/common';
import { tokens } from '../../theme/tokens';
import { money } from './money';
import { isOpen, StartGuideCard, useGuide } from './StartGuide';
import { useMe } from './StaffShell';
import { Card } from './ui';

/** أعلى الرئيسية للمدير: دليل البدء، وفي التجربة معه كيف يجرّب عين ولي الأمر، وسعر مدرسته. */
export function TrialHome() {
  const guide = useGuide();
  if (!isOpen(guide.data)) return null;
  if (!guide.data.trial) return <StartGuideCard guide={guide.data} onClosed={guide.reload} />;
  return (
    <div className="trial-home">
      <StartGuideCard guide={guide.data} onClosed={guide.reload} />
      <Stack gap="lg">
        <TryAsGuardian />
        <Price />
      </Stack>
    </div>
  );
}

function TryAsGuardian() {
  const { t } = useTranslation();
  return (
    <Card p="lg">
      <Text fw={700}>{t('guide.guardian')}</Text>
      <Text mt="xs" fz="sm" lh={1.8}>
        {t('guide.guardianText')}
      </Text>
      <Text mt="xs" fz="sm" c="dimmed" lh={1.8}>
        {t('guide.guardianNote')}
      </Text>
    </Card>
  );
}

function Price() {
  const { t } = useTranslation();
  const owner = useMe().permissions.includes('core.billing.read');
  const price = useLoad(async () => {
    if (!owner) return null;
    const order = await unwrap(staffApi.core.GET('/subscription/order'));
    if (order.obstacle) return null;
    const students = Math.max(order.expected ?? 0, order.enrolled, 1);
    const offers = await unwrap(staffApi.core.GET('/subscription/offers', { params: { query: { students, term_years: 1, installments: 1 } } }));
    const complete = offers.find((o) => o.plan === 'sis-complete');
    return complete ? { students, net: complete.quote.net } : null;
  }, [owner]);
  if (!price.data) return null;
  return (
    <Card p="lg">
      <Text fw={700}>{t('guide.price')}</Text>
      <Text mt="xs" fz="sm" c="dimmed">
        {t('guide.priceFor', { students: money(price.data.students) })}
      </Text>
      <Text fz={tokens.font.size.stat} fw={700} data-testid="trial-price">
        {t('money.sar', { amount: money(price.data.net) })}
      </Text>
      <Text fz="sm" c="dimmed" lh={1.8}>
        {t('guide.priceNote')}
      </Text>
      <Button component={Link} to="/subscription" variant="default" mt="md" fullWidth>
        {t('guide.plans')}
      </Button>
    </Card>
  );
}
