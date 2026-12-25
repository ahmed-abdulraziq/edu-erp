import { AppShell, Box, Burger, Button, Center, Group, Loader, NavLink, Stack, Text } from '@mantine/core';
import { useDisclosure, useMediaQuery } from '@mantine/hooks';
import { createContext, useContext } from 'react';
import { useTranslation } from 'react-i18next';
import { NavLink as RouterLink, Outlet, useNavigate } from 'react-router';
import { staffApi, unwrap, type CoreModel } from '../../api/client';
import { sessions } from '../../auth/session';
import { LoadState, Logo, useLoad } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { NotificationsBell } from './NotificationsBell';
import { canSeeAdmissions } from './admissions/shared';
import { canSeeDocuments } from './documents/shared';
import { canSeeMessages } from './messages/shared';
import { reportsOf } from './reports/access';
import { StageBanner } from './subscription/StageBanner';
import { SuspendedPage } from './subscription/SuspendedPage';
import { canEnter, canManage, canSeeAll } from './results/shared';

type Me = CoreModel<'MeResponse'>;
const MeContext = createContext<Me | undefined>(undefined);
export const useMe = (): Me => useContext(MeContext)!;

export const can = (me: Me, feature: string, permission: string) => me.features.includes(feature) && me.permissions.includes(permission);

/** هيكل بوابة الموظفين كما في لوحة الشاشات: قائمة جانبية (يمين في العربية) والمحتوى. */
export function StaffShell() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const [opened, { toggle, close }] = useDisclosure();
  const desktop = useMediaQuery('(min-width: 48em)'); // نقطة sm: الشريط العلوي للجوال وحده
  const me = useLoad(() => unwrap(staffApi.core.GET('/auth/me')), []);

  const signOut = () => {
    sessions.clear('staff');
    navigate('/login', { replace: true });
  };

  return (
    <LoadState loaded={me}>
      {(data) => {
        if (['suspended', 'cancelled', 'terminated'].includes(data.subscription_state ?? '')) return <SuspendedPage me={data} onSignOut={signOut} />;
        const school = localized(data.profile?.school_name, locale);
        const items = [
          { to: '/', label: t('nav.home'), show: true },
          { to: '/academic', label: t('nav.academic'), show: can(data, 'sis.students', 'sis.student.read') },
          { to: '/students', label: t('nav.students'), show: can(data, 'sis.students', 'sis.student.read') },
          { to: '/admissions', label: t('nav.admissions'), show: canSeeAdmissions(data) },
          { to: '/calendar', label: t('nav.calendar'), show: can(data, 'sis.students', 'sis.student.read') },
          { to: '/attendance', label: t('nav.attendance'), show: can(data, 'sis.attendance', 'sis.attendance.read') },
          { to: '/results', label: t(canSeeAll(data) ? 'nav.results' : 'nav.resultsTeacher'), show: canSeeAll(data) || canEnter(data) },
          { to: '/results/template', label: t('nav.resultTemplate'), show: canManage(data) },
          { to: '/documents', label: t('nav.documents'), show: canSeeDocuments(data) },
          { to: '/messages', label: t('nav.messages'), show: canSeeMessages(data) },
          { to: '/collect', label: t('nav.collect'), show: can(data, 'sis.fees', 'sis.fees.read') },
          { to: '/invoices', label: t('nav.invoices'), show: can(data, 'sis.fees', 'sis.fees.read') },
          { to: '/fees', label: t('nav.fees'), show: can(data, 'sis.fees', 'sis.fees.read') },
          { to: '/reports', label: t('nav.reports'), show: reportsOf(data).length > 0 },
          { to: '/staff', label: t('nav.staff'), show: data.permissions.includes('core.users.read') },
          { to: '/subscription', label: t('nav.subscription'), show: data.permissions.includes('core.billing.read') },
        ];
        return (
          <MeContext.Provider value={data}>
            <AppShell navbar={{ width: tokens.size.sidebar, breakpoint: 'sm', collapsed: { mobile: !opened } }} header={{ height: 56, collapsed: desktop }} padding={0}>
              <AppShell.Header hiddenFrom="sm" px="md">
                <Group h="100%" justify="space-between" wrap="nowrap">
                  <Burger opened={opened} onClick={toggle} size="sm" aria-label={t('nav.main')} />
                  <Text fw={700} truncate flex={1} miw={0}>
                    {school}
                  </Text>
                  <Group gap={4} wrap="nowrap">
                    {!desktop && <NotificationsBell />}
                    <LanguageSwitch variant="subtle" />
                  </Group>
                </Group>
              </AppShell.Header>
              <AppShell.Navbar p="md" style={{ overflowY: 'auto', borderColor: tokens.color.border }}>
                <Stack gap="lg" h="100%">
                  <Group gap={10} wrap="nowrap">
                    <Logo size={36} />
                    <div style={{ minWidth: 0, flex: 1 }}>
                      <Text fw={700} fz={tokens.font.size.body} truncate data-testid="school-name">
                        {school}
                      </Text>
                    </div>
                    {desktop && <NotificationsBell />}
                  </Group>
                  <nav aria-label={t('nav.main')}>
                    <Stack gap={2}>
                      {items.filter((i) => i.show).map((item) => (
                        <NavLink
                          key={item.to}
                          component={RouterLink}
                          to={item.to}
                          end={item.to === '/' || item.to === '/results'}
                          label={item.label}
                          onClick={close}
                          styles={{ root: { borderRadius: tokens.radius.sm, minHeight: tokens.size.control }, label: { fontSize: tokens.font.size.body } }}
                        />
                      ))}
                    </Stack>
                  </nav>
                  <Stack gap="xs" mt="auto" pt="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
                    <Text fz="xs" c="dimmed" truncate>
                      {localized(data.display_name, locale)}
                    </Text>
                    <Group gap="xs" wrap="nowrap" justify="space-between">
                      <Box visibleFrom="sm">
                        <LanguageSwitch />
                      </Box>
                      <Button variant="subtle" color="gray" size="sm" px="xs" onClick={signOut}>
                        {t('action.signOut')}
                      </Button>
                    </Group>
                  </Stack>
                </Stack>
              </AppShell.Navbar>
              <AppShell.Main>
                <Stack p={{ base: 'md', sm: tokens.space.page }} gap="lg" maw={1200}>
                  <StageBanner me={data} />
                  <Outlet />
                </Stack>
              </AppShell.Main>
            </AppShell>
          </MeContext.Provider>
        );
      }}
    </LoadState>
  );
}

export function PageLoader() {
  return (
    <Center py="xl">
      <Loader size="sm" />
    </Center>
  );
}
