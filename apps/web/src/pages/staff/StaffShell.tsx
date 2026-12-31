import { Alert, Anchor, AppShell, Box, Burger, Button, Center, Group, Loader, NavLink, Stack, Text } from '@mantine/core';
import { useDisclosure, useMediaQuery } from '@mantine/hooks';
import { createContext, useContext } from 'react';
import { useTranslation } from 'react-i18next';
import { NavLink as RouterLink, Outlet, useNavigate } from 'react-router';
import { ApiError, signOut, staffApi, unwrap, viewedSchool, type CoreModel } from '../../api/client';
import { LoadState, Logo, useLoad } from '../../components/common';
import { LanguageSwitch, useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { NotificationsBell } from './NotificationsBell';
import { canSeeAdmissions } from './admissions/shared';
import { canSeeDocuments } from './documents/shared';
import { canSeeMessages } from './messages/shared';
import { canManageData } from './privacy/shared';
import { reportsOf } from './reports/access';
import { StageBanner } from './subscription/StageBanner';
import { SuspendedPage } from './subscription/SuspendedPage';
import { canEnter, canManage, canSeeAll } from './results/shared';

/** viewed: موظف مجموعة داخل مدرسة منها. group: مجموعة المدرسة، لمن يديرها. */
type Me = CoreModel<'MeResponse'> & { viewed?: { group: CoreModel<'LocalizedText'> }; group?: CoreModel<'SchoolGroup'> | null };
const MeContext = createContext<Me | undefined>(undefined);
export const useMe = (): Me => useContext(MeContext)!;

export const can = (me: Me, feature: string, permission: string) => me.features.includes(feature) && me.permissions.includes(permission);

/** إذنه على المدرسة كلها، لا على فرع: لما لا يعمل إلا على المدرسة كلها. */
export const wholeSchool = (me: Me, permission: string) => me.permissions.includes(permission) && !me.campus_permissions?.includes(permission);

export const isGroup = (me: Me) => me.profile?.kind === 'group_staff' && !me.viewed;

const groupReads = ['sis.student.read', 'sis.attendance.read', 'sis.results.read', 'sis.fees.read'];

async function loadMe(): Promise<Me> {
  const me = await unwrap(staffApi.core.GET('/auth/me'));
  const id = viewedSchool();
  if (id && me.profile) {
    // داخل مدرسة من مدارس المجموعة: أذونات القراءة وحدها، وما تعمل به تلك المدرسة
    const { name, schools } = await unwrap(staffApi.core.GET('/group'));
    const school = schools.find((s) => s.tenant_id === id);
    if (!school?.detailed) throw new ApiError(403, school ? 'details_not_shared' : 'school_unknown');
    return { ...me, viewed: { group: name }, permissions: groupReads, campus_permissions: [], campuses: [], features: school.features, profile: { ...me.profile, school_name: school.name } };
  }
  if (me.profile?.kind !== 'group_staff' && me.permissions.includes('core.org.manage')) {
    const { data } = await staffApi.core.GET('/school-group').catch(() => ({ data: undefined }));
    return { ...me, group: data?.group ?? null };
  }
  return me;
}

interface Item {
  to: string;
  label: string;
  show: boolean;
}

const schoolItems = (me: Me): Item[] => [
  { to: '/', label: 'nav.home', show: true },
  { to: '/academic', label: 'nav.academic', show: can(me, 'sis.students', 'sis.student.read') },
  { to: '/students', label: 'nav.students', show: can(me, 'sis.students', 'sis.student.read') },
  { to: '/admissions', label: 'nav.admissions', show: canSeeAdmissions(me) },
  { to: '/calendar', label: 'nav.calendar', show: can(me, 'sis.students', 'sis.student.read') },
  { to: '/attendance', label: 'nav.attendance', show: can(me, 'sis.attendance', 'sis.attendance.read') },
  { to: '/results', label: canSeeAll(me) ? 'nav.results' : 'nav.resultsTeacher', show: canSeeAll(me) || canEnter(me) },
  { to: '/results/template', label: 'nav.resultTemplate', show: canManage(me) },
  { to: '/documents', label: 'nav.documents', show: canSeeDocuments(me) },
  { to: '/messages', label: 'nav.messages', show: canSeeMessages(me) },
  { to: '/collect', label: 'nav.collect', show: can(me, 'sis.fees', 'sis.fees.read') },
  { to: '/invoices', label: 'nav.invoices', show: can(me, 'sis.fees', 'sis.fees.read') },
  { to: '/fees', label: 'nav.fees', show: can(me, 'sis.fees', 'sis.fees.read') },
  { to: '/reports', label: 'nav.reports', show: reportsOf(me).length > 0 },
  { to: '/staff', label: 'nav.staff', show: me.permissions.includes('core.users.read') },
  { to: '/roles', label: 'nav.roles', show: me.permissions.includes('core.roles.manage') },
  { to: '/group', label: 'nav.group', show: !!me.group },
  { to: '/audit', label: 'nav.audit', show: me.permissions.includes('core.audit.read') },
  { to: '/data-requests', label: 'nav.data', show: canManageData(me) },
  { to: '/subscription', label: 'nav.subscription', show: me.permissions.includes('core.billing.read') },
];

const groupItems = (me: Me): Item[] => [
  { to: '/', label: 'nav.groupHome', show: true },
  { to: '/schools', label: 'nav.schools', show: me.permissions.includes('core.group.read') },
  { to: '/group/reports', label: 'nav.reports', show: me.permissions.includes('sis.group.read') },
  { to: '/group/templates', label: 'nav.templates', show: me.permissions.includes('core.group.templates') },
  { to: '/staff', label: 'nav.staff', show: me.permissions.includes('core.users.read') },
  { to: '/subscription', label: 'nav.groupContract', show: me.permissions.includes('core.billing.read') },
];

const viewItems = (me: Me): Item[] => [
  { to: '/students', label: 'nav.students', show: can(me, 'sis.students', 'sis.student.read') },
  { to: '/attendance', label: 'nav.attendance', show: can(me, 'sis.attendance', 'sis.attendance.read') },
  { to: '/results', label: 'nav.results', show: canSeeAll(me) },
  { to: '/invoices', label: 'nav.invoices', show: can(me, 'sis.fees', 'sis.fees.read') },
  { to: '/reports', label: 'nav.reports', show: reportsOf(me).length > 0 },
];

/** هيكل بوابة الموظفين كما في لوحة الشاشات: قائمة جانبية (يمين في العربية) والمحتوى. */
export function StaffShell() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const [opened, { toggle, close }] = useDisclosure();
  const desktop = useMediaQuery('(min-width: 48em)'); // نقطة sm: الشريط العلوي للجوال وحده
  const me = useLoad(loadMe, []);

  const leave = () => {
    signOut('staff');
    navigate('/login', { replace: true });
  };

  return (
    <LoadState loaded={me}>
      {(data) => {
        if (['suspended', 'cancelled', 'terminated'].includes(data.subscription_state ?? '')) return <SuspendedPage me={data} onSignOut={leave} />;
        const school = localized(data.profile?.school_name, locale);
        const items = isGroup(data) ? groupItems(data) : data.viewed ? viewItems(data) : schoolItems(data);
        const place = data.campuses?.map((c) => localized(c.name, locale)).join(t('list.separator'));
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
                      {place && (
                        <Text fz="xs" c="dimmed" truncate data-testid="my-campus">
                          {place}
                        </Text>
                      )}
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
                          label={t(item.label)}
                          onClick={close}
                          styles={{ root: { borderRadius: tokens.radius.sm, minHeight: tokens.size.control }, label: { fontSize: tokens.font.size.body } }}
                        />
                      ))}
                    </Stack>
                  </nav>
                  <Stack gap="xs" mt="auto" pt="md" style={{ borderTop: `1px solid ${tokens.color.divider}` }}>
                    <Group gap="xs" wrap="nowrap" justify="space-between">
                      <Text fz="xs" c="dimmed" truncate>
                        {localized(data.display_name, locale)}
                      </Text>
                      <Anchor component={RouterLink} to="/devices" fz="xs" onClick={close} style={{ whiteSpace: 'nowrap' }}>
                        {t('devices.link')}
                      </Anchor>
                    </Group>
                    <Group gap="xs" wrap="nowrap" justify="space-between">
                      <Box visibleFrom="sm">
                        <LanguageSwitch />
                      </Box>
                      <Button variant="subtle" color="gray" size="sm" px="xs" onClick={leave}>
                        {t('action.signOut')}
                      </Button>
                    </Group>
                  </Stack>
                </Stack>
              </AppShell.Navbar>
              <AppShell.Main>
                <Stack p={{ base: 'md', sm: tokens.space.page }} gap="lg" maw={1200}>
                  {data.viewed ? <ViewBanner group={localized(data.viewed.group, locale)} school={school} /> : <StageBanner me={data} />}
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

/** داخل مدرسة من المجموعة: قراءة فقط، والمدرسة ترى الدخول. والرجوع تحميل جديد: التطبيق هنا تحت عنوان المدرسة. */
function ViewBanner({ group, school }: { group: string; school: string }) {
  const { t } = useTranslation();
  return (
    <Alert variant="light" color="blue" role="status" data-testid="view-banner">
      <Group justify="space-between" wrap="wrap" gap="sm">
        <Text fz="sm" flex={1} miw={240}>
          {t('group.view.banner', { school })}
        </Text>
        <Button component="a" href="/schools" size="sm" variant="default">
          {t('group.view.back', { group })}
        </Button>
      </Group>
    </Alert>
  );
}

export function PageLoader() {
  return (
    <Center py="xl">
      <Loader size="sm" />
    </Center>
  );
}
