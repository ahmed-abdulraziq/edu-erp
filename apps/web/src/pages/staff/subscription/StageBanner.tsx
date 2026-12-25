import { Alert, Button, Group, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { daysFromNow } from '../money';

const inDays = (days: number, locale: 'ar' | 'en') => new Intl.NumberFormat(`${locale}-u-nu-latn`, { style: 'unit', unit: 'day', unitDisplay: 'long' }).format(days);

/** تنبيه في كل صفحة: مالك الحساب وحده يعرف السبب، وبقية الموظفين يعرفون لماذا لا يُحفظ ما يكتبون. وفي التجربة يعرف الجميع أن ما يصدر للتجربة. */
export function StageBanner({ me }: { me: CoreModel<'MeResponse'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const here = useLocation().pathname === '/subscription';
  const owner = me.permissions.includes('core.billing.read');
  const state = me.subscription_state;
  const early = owner && (state === 'trial' || state === 'read_only');
  const mine = useLoad(() => (early ? unwrap(staffApi.core.GET('/subscription')) : Promise.resolve(null)), [early]);
  if (here || (state !== 'trial' && state !== 'read_only' && !(state === 'grace' && owner))) return null;
  const trial = state === 'trial';
  const over = state === 'read_only' && mine.data?.contracted === false;
  const until = mine.data?.stage.until;
  const left = until ? daysFromNow(until, locale).days : 0;
  const text = state === 'grace' ? 'sub.banner.grace' : owner ? 'sub.banner.readOnly' : 'sub.banner.readOnlyStaff';
  return (
    <Alert variant="light" color={trial ? 'blue' : state === 'grace' ? 'yellow' : 'orange'} role="status" data-testid="stage-banner">
      <Group justify="space-between" wrap="wrap" gap="sm">
        <Text fz="sm" flex={1} miw={240}>
          {(trial || over) && (
            <>
              <Text span fz="sm" fw={700}>
                {over ? t('trial.over') : until ? t('trial.left', { days: left > 0 ? inDays(left, locale) : t('trial.daysToday') }) : t('trial.staff')}
              </Text>{' '}
            </>
          )}
          {trial ? t('trial.text') : over ? t('trial.overText') : t(text)}
        </Text>
        {owner && (
          <Button component={Link} to="/subscription" size="sm" variant={trial || over ? 'filled' : 'default'}>
            {t(trial || over ? 'trial.subscribe' : 'sub.banner.open')}
          </Button>
        )}
      </Group>
    </Alert>
  );
}
