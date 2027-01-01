import { Box, Button, Group, Stack, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';
import { NavLink, Outlet, useNavigate } from 'react-router';
import { opsApi, signOut, unwrap } from '../../api/client';
import { Logo, useLoad } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';

/** لوحة التشغيل الداخلية: شريط علوي كما في لوحة الشاشات، والمحتوى تحته. */
export function OpsShell() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const me = useLoad(() => unwrap(opsApi.core.GET('/auth/me')), []);

  return (
    <Box mih="100vh">
      <Box component="header" bg={tokens.color.text} c="#fff" px={{ base: 'md', sm: tokens.space.page }} py="sm">
        <Group justify="space-between" wrap="wrap" gap="sm">
          <Group gap="sm">
            <Logo size={32} />
            <Text fw={700}>{t('auth.ops.title')}</Text>
            <Group component="nav" gap="md" ms="md" aria-label={t('nav.main')}>
              {[
                { to: '/ops', label: t('ops.nav.schools') },
                { to: '/ops/groups', label: t('ops.nav.groups') },
                { to: '/ops/billing', label: t('ops.nav.billing') },
                { to: '/ops/operators', label: t('ops.nav.operators') },
                { to: '/ops/audit', label: t('ops.nav.audit') },
              ].map((item) => (
                <NavLink key={item.to} to={item.to} end={item.to === '/ops'} style={({ isActive }) => ({ color: '#fff', opacity: isActive ? 1 : 0.75, fontWeight: isActive ? 700 : 400, textDecoration: 'none' })}>
                  {item.label}
                </NavLink>
              ))}
            </Group>
          </Group>
          <Group gap="sm">
            {me.data && (
              <NavLink to="/ops/devices" title={t('devices.link')} style={{ color: '#fff', opacity: 0.85, fontSize: 14 }} data-testid="operator-name">
                {localized(me.data.display_name, locale)}
              </NavLink>
            )}
            <LanguageSwitch variant="subtle" color="white" />
            <Button
              variant="subtle"
              color="gray.2"
              size="sm"
              onClick={() => {
                signOut('ops');
                navigate('/ops/login', { replace: true });
              }}
            >
              {t('action.signOut')}
            </Button>
          </Group>
        </Group>
      </Box>
      <Stack component="main" p={{ base: 'md', sm: tokens.space.page }} gap="lg" maw={1280} mx="auto">
        <Outlet />
      </Stack>
    </Box>
  );
}
