import { Alert, Anchor, Badge, Button, Grid, Group, Modal, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams } from 'react-router';
import { staffApi, unwrap, type CoreModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { PlaceSelect, RoleSelect } from './roles/PlaceSelect';
import { loadCampuses, useRoleName, type Role } from './roles/shared';
import { isGroup, useMe, wholeSchool } from './StaffShell';
import { Row } from './subscription/shared';
import { Card, CardTitle, formatDate, Ltr, PageHeader, StatusBadge } from './ui';

type Member = CoreModel<'StaffMember'>;
type Held = Member['roles'][number];
interface Options {
  roles: Role[];
  campuses: CoreModel<'Campus'>[];
}

/** موظف بأدواره وفروعه، وإنهاء عمله. */
export function StaffMemberPage() {
  const { t } = useTranslation();
  const { profileId } = useParams();
  const me = useMe();
  const loaded = useLoad(async () => {
    const [staff, roles, campuses] = await Promise.all([unwrap(staffApi.core.GET('/staff')), unwrap(staffApi.core.GET('/roles')), isGroup(me) ? [] : loadCampuses()]);
    return { member: staff.find((m) => m.profile_id === profileId), roles, campuses };
  }, [profileId]);
  return (
    <LoadState loaded={loaded}>
      {({ member, ...options }) =>
        member ? (
          <MemberView key={member.profile_id} first={member} options={options} />
        ) : (
          <Card p="lg">
            <Text c="dimmed">{t('error.staff_unknown')}</Text>
          </Card>
        )
      }
    </LoadState>
  );
}

function MemberView({ first, options }: { first: Member; options: Options }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const nameOf = useRoleName();
  const [member, setMember] = useState(first);
  const [editing, setEditing] = useState<Held | 'new'>();
  const [error, setError] = useState<unknown>();
  const manages = me.permissions.includes('core.roles.assign') && !member.self;
  const placeOf = (id: string | null) => (id ? localized(options.campuses.find((c) => c.id === id)?.name, locale) : t(isGroup(me) ? 'staffPage.wholeGroup' : 'staffPage.whole'));
  const limited = member.roles.length > 0 && member.roles.every((r) => r.campus_id);
  const change = async (roles: { role_id: string; campus_id: string | null }[]) => {
    const saved = await unwrap(staffApi.core.PUT('/staff/{profileId}/roles', { params: { path: { profileId: member.profile_id } }, body: { roles } }));
    if (saved) setMember(saved);
  };
  const keep = (without?: Held) => member.roles.filter((r) => r !== without).map((r) => ({ role_id: r.role_id, campus_id: r.campus_id ?? null }));
  const remove = async (role: Held) => {
    setError(undefined);
    await change(keep(role)).catch(setError);
  };
  return (
    <>
      <div>
        <Anchor component={Link} to="/staff" fz="sm">
          {t('staffPage.title')}
        </Anchor>
        <PageHeader
          title={localized(member.display_name, locale)}
          subtitle={
            <>
              {member.email && <Ltr>{member.email}</Ltr>} · {t('staffPage.since', { date: formatDate(member.since, locale) })}
            </>
          }
          actions={<StatusBadge status={member.status} prefix="profileStatus" />}
        />
      </div>
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, md: 8 }}>
          <Stack gap="lg">
            <Card>
              <CardTitle
                actions={
                  manages && (
                    <Button size="sm" variant="default" onClick={() => setEditing('new')}>
                      {t('staffPage.addRole')}
                    </Button>
                  )
                }
              >
                {t('staffPage.roles')}
              </CardTitle>
              {options.campuses.length > 1 && (
                <Text fz="sm" c="dimmed" px="lg" pt="sm">
                  {t('staffPage.limitNote')}
                </Text>
              )}
              <Table.ScrollContainer minWidth={480}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead bg={tokens.color.surfaceMuted}>
                    <Table.Tr>
                      <Table.Th>{t('staffPage.role')}</Table.Th>
                      <Table.Th>{t('staffPage.place')}</Table.Th>
                      <Table.Th>{t('staffPage.from')}</Table.Th>
                      <Table.Th />
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {member.roles.map((r) => (
                      <Table.Tr key={`${r.role_id}-${r.campus_id ?? ''}`}>
                        <Table.Td fw={600}>{nameOf(r)}</Table.Td>
                        <Table.Td>
                          <Badge variant="light" radius="sm" tt="none" color={r.campus_id ? 'blue' : 'gray'}>
                            {placeOf(r.campus_id)}
                          </Badge>
                        </Table.Td>
                        <Table.Td>{formatDate(r.since, locale)}</Table.Td>
                        <Table.Td>
                          {manages && (
                            <Group gap={4} justify="flex-end" wrap="nowrap">
                              <Button size="compact-sm" variant="subtle" onClick={() => setEditing(r)}>
                                {t('staffPage.change')}
                              </Button>
                              {member.roles.length > 1 && (
                                <Button size="compact-sm" variant="subtle" color="red" onClick={() => remove(r)}>
                                  {t('staffPage.take')}
                                </Button>
                              )}
                            </Group>
                          )}
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            </Card>
            <ErrorAlert error={error} />
            {member.self && <Alert variant="light">{t('error.own_roles')}</Alert>}
            {manages && member.status === 'active' && <SignOut member={member} />}
            {manages && <End member={member} />}
          </Stack>
        </Grid.Col>
        <Grid.Col span={{ base: 12, md: 4 }}>
          <Sees member={member} roles={options.roles} placeOf={placeOf} limited={limited} />
        </Grid.Col>
      </Grid>
      {editing && (
        <RoleModal
          options={options}
          held={editing === 'new' ? undefined : editing}
          kind={member.kind}
          onClose={() => setEditing(undefined)}
          onSave={async (role) => {
            await change([...keep(editing === 'new' ? undefined : editing), role]);
            setEditing(undefined);
          }}
        />
      )}
    </>
  );
}

function RoleModal({ options, held, kind, onClose, onSave }: { options: Options; held?: Held; kind: string; onClose: () => void; onSave: (role: { role_id: string; campus_id: string | null }) => Promise<void> }) {
  const { t } = useTranslation();
  const me = useMe();
  const [role, setRole] = useState<string | null>(held?.role_id ?? null);
  const [campus, setCampus] = useState<string | null>(held?.campus_id ?? null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await onSave({ role_id: role!, campus_id: campus });
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t(held ? 'staffPage.changeRole' : 'staffPage.addRole')}>
      <Stack>
        <RoleSelect roles={options.roles.filter((r) => r.kinds.includes(kind))} value={role} onChange={setRole} />
        <PlaceSelect campuses={options.campuses} value={campus} onChange={setCampus} />
        <Text fz="sm" c="dimmed">
          {t('staffPage.when')}
        </Text>
        <ErrorAlert error={error} />
        <Button loading={busy} disabled={!role || (campus === null && !wholeSchool(me, 'core.roles.assign'))} onClick={save}>
          {t('action.save')}
        </Button>
      </Stack>
    </Modal>
  );
}

/** ما تفتحه أدواره مجتمعة، وأين. */
function Sees({ member, roles, placeOf, limited }: { member: Member; roles: Role[]; placeOf: (id: string | null) => string; limited: boolean }) {
  const { t } = useTranslation();
  const areas = new Map<string, Set<string | null>>();
  for (const held of member.roles) {
    const role = roles.find((r) => r.id === held.role_id);
    // المقصور على فرع لا يصله ما هو للمدرسة كلها، ولو كان في دوره
    for (const code of (held.campus_id ? role?.campus_permissions : role?.permissions) ?? []) {
      const area = code.split('.')[1]!;
      areas.set(area, (areas.get(area) ?? new Set()).add(held.campus_id ?? null));
    }
  }
  const known = ['student', 'attendance', 'results', 'fees', 'admissions', 'documents', 'messages', 'health', 'users', 'billing', 'group'].filter((a) => areas.has(a));
  return (
    <Card>
      <CardTitle>{t('staffPage.sees')}</CardTitle>
      <div style={{ padding: '4px 20px 16px' }}>
        {known.map((area) => {
          const places = areas.get(area)!;
          return <Row key={area} label={t(`staffPage.area.${area}`)} value={places.has(null) ? placeOf(null) : [...places].map(placeOf).join(t('list.separator'))} />;
        })}
        {limited && (
          <Text fz="xs" c="dimmed" mt="sm" lh={1.7}>
            {t('staffPage.siblingNote')}
          </Text>
        )}
      </div>
    </Card>
  );
}

/** جهاز ضاع أو تُرك مفتوحًا: يخرج من كل أجهزته، ويبقى موظفًا كما هو. */
function SignOut({ member }: { member: Member }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [asking, setAsking] = useState(false);
  const [done, setDone] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const run = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.core.POST('/staff/{profileId}/sign-out', { params: { path: { profileId: member.profile_id } } }));
      setDone(true);
      setAsking(false);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <Card p="lg">
      <Text fw={700}>{t('staffPage.signOut')}</Text>
      <Text fz="sm" c="dimmed" mt={4} mb="md">
        {t('staffPage.signOutNote')}
      </Text>
      {done ? (
        <Text fz="sm" c="teal" role="status">
          {t('staffPage.signedOut')}
        </Text>
      ) : (
        <Button variant="default" onClick={() => setAsking(true)}>
          {t('staffPage.signOut')}
        </Button>
      )}
      <Modal opened={asking} onClose={() => setAsking(false)} title={t('staffPage.signOutAsk', { name: localized(member.display_name, locale) })}>
        <Stack>
          <Text fz="sm">{t('staffPage.signOutNote')}</Text>
          <ErrorAlert error={error} />
          <Button color="red" loading={busy} onClick={run}>
            {t('staffPage.signOut')}
          </Button>
        </Stack>
      </Modal>
    </Card>
  );
}

function End({ member }: { member: Member }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const end = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.core.POST('/staff/{profileId}/end', { params: { path: { profileId: member.profile_id } } }));
      navigate('/staff');
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Card p="lg">
      <Text fw={700}>{t('staffPage.end')}</Text>
      <Text fz="sm" c="dimmed" mt={4} mb="md">
        {t('staffPage.endNote')}
      </Text>
      <Button variant="default" c="red" onClick={() => setAsking(true)}>
        {t('staffPage.end')}
      </Button>
      <Modal opened={asking} onClose={() => setAsking(false)} title={t('staffPage.endAsk', { name: localized(member.display_name, locale) })}>
        <Stack>
          <Text fz="sm">{t('staffPage.endNote')}</Text>
          <ErrorAlert error={error} />
          <Button color="red" loading={busy} onClick={end}>
            {t('staffPage.end')}
          </Button>
        </Stack>
      </Modal>
    </Card>
  );
}
