import { Alert, Button, Group, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { daysFromNow } from '../money';
import { formatDate } from '../ui';

const inDays = (days: number, locale: 'ar' | 'en') => new Intl.NumberFormat(`${locale}-u-nu-latn`, { style: 'unit', unit: 'day', unitDisplay: 'long' }).format(days);

/** تنبيه في كل صفحة: مالك الحساب وحده يعرف السبب، وبقية الموظفين يعرفون لماذا لا يُحفظ ما يكتبون. وفي التجربة يعرف الجميع أن ما يصدر للتجربة. */
export function StageBanner({ me }: { me: CoreModel<'MeResponse'> }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const here = useLocation().pathname === '/subscription';
  const owner = me.permissions.includes('core.billing.read');
  const state = me.subscription_state;
  const early = owner && (state === 'trial' || state === 'read_only' || state === 'grace');
  const mine = useLoad(() => (early ? unwrap(staffApi.core.GET('/subscription')) : Promise.resolve(null)), [early]);
  if (here || (state !== 'trial' && state !== 'read_only' && !(state === 'grace' && owner))) return null;
  // تأخُّر عقد المجموعة ليس شأن المدرسة ما دام كل شيء يعمل
  if (state === 'grace' && (!mine.data || mine.data.covered_by)) return null;
  const covered = !!mine.data?.covered_by;
  const left = !!mine.data?.left_group;
  const trial = state === 'trial';
  const over = state === 'read_only' && mine.data?.contracted === false;
  const until = mine.data?.stage.until;
  const days = until ? daysFromNow(until, locale).days : 0;
  const text = covered ? 'sub.covered.stopped' : state === 'grace' ? 'sub.banner.grace' : owner ? 'sub.banner.readOnly' : 'sub.banner.readOnlyStaff';
  return (
    <Alert variant="light" color={trial ? 'blue' : state === 'grace' ? 'yellow' : 'orange'} role="status" data-testid="stage-banner">
      <Group justify="space-between" wrap="wrap" gap="sm">
        <Text fz="sm" flex={1} miw={240}>
          {(trial || over || left) && (
            <>
              <Text span fz="sm" fw={700}>
                {left ? t('sub.left.title') : over ? t('trial.over') : until ? t('trial.left', { days: days > 0 ? inDays(days, locale) : t('trial.daysToday') }) : t('trial.staff')}
              </Text>{' '}
            </>
          )}
          {trial ? t('trial.text') : left && state === 'grace' ? t('sub.left.text', { date: formatDate(until, locale) }) : over ? t('trial.overText') : t(text)}
        </Text>
        {owner && (
          <Button component={Link} to="/subscription" size="sm" variant={trial || over || left ? 'filled' : 'default'}>
            {t(trial || over || left ? 'trial.subscribe' : 'sub.banner.open')}
          </Button>
        )}
      </Group>
    </Alert>
  );
}
