import { Alert, Button, Group, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';
import type { CoreModel } from '../../../api/client';

/** تنبيه في كل صفحة: مالك الحساب وحده يعرف السبب، وبقية الموظفين يعرفون لماذا لا يُحفظ ما يكتبون. */
export function StageBanner({ me }: { me: CoreModel<'MeResponse'> }) {
  const { t } = useTranslation();
  const here = useLocation().pathname === '/subscription';
  const owner = me.permissions.includes('core.billing.read');
  const state = me.subscription_state;
  if (here || (state !== 'read_only' && !(state === 'grace' && owner))) return null;
  return (
    <Alert variant="light" color={state === 'grace' ? 'yellow' : 'orange'} role="status" data-testid="stage-banner">
      <Group justify="space-between" wrap="wrap" gap="sm">
        <Text fz="sm" flex={1} miw={240}>
          {t(state === 'grace' ? 'sub.banner.grace' : owner ? 'sub.banner.readOnly' : 'sub.banner.readOnlyStaff')}
        </Text>
        {owner && (
          <Button component={Link} to="/subscription" size="sm" variant="default">
            {t('sub.banner.open')}
          </Button>
        )}
      </Group>
    </Alert>
  );
}
