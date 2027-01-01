import { Alert, Anchor, Badge, Button, Group, Modal, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { normalizePhone } from '../ops/provision';
import { PlaceSelect, RoleSelect } from './roles/PlaceSelect';
import { kindOf, loadCampuses, useRoleName } from './roles/shared';
import { isGroup, useMe, wholeSchool } from './StaffShell';
import { Card, Ltr, PageHeader, StatusBadge } from './ui';

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function Invite({ onDone }: { onDone: (email: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [opened, { open, close }] = useDisclosure();
  const [v, setV] = useState({ nameAr: '', nameEn: '', email: '', phone: '' });
  const [roleId, setRoleId] = useState<string | null>(null);
  const [campus, setCampus] = useState<string | null>(null);
  const options = useLoad(async () => (opened ? { roles: await unwrap(staffApi.core.GET('/roles')), campuses: isGroup(me) ? [] : await loadCampuses() } : undefined), [opened]);
  const role = options.data?.roles.find((r) => r.id === roleId && r.assignable);
  const placed = campus !== null || wholeSchool(me, 'core.users.invite');
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const phoneOk = !v.phone.trim() || normalizePhone(v.phone) !== null;
  const valid = v.nameAr.trim() && emailPattern.test(v.email.trim()) && phoneOk && role && placed;
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(
        staffApi.core.POST('/staff/invitations', {
          body: {
            email: v.email.trim(),
            display_name: { ar: v.nameAr.trim(), en: v.nameEn.trim() || null },
            role: role!.code,
            kind: kindOf(role!),
            campus_id: campus,
            locale,
            phone: v.phone.trim() ? normalizePhone(v.phone) : null,
          },
        }),
      );
      onDone(v.email.trim());
      setV({ nameAr: '', nameEn: '', email: '', phone: '' });
      close();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <>
      <Button onClick={open}>{t('staffPage.invite')}</Button>
      <Modal opened={opened} onClose={close} title={t('staffPage.invite')} size="lg">
        <Stack>
          <Text fz="sm" c="dimmed">
            {t('staffPage.inviteHint')}
          </Text>
          <SimpleGrid cols={{ base: 1, sm: 2 }}>
            <TextInput label={t('student.field.nameAr')} required value={v.nameAr} onChange={(e) => setV({ ...v, nameAr: e.currentTarget.value })} />
            <TextInput label={t('student.field.nameEn')} dir="ltr" value={v.nameEn} onChange={(e) => setV({ ...v, nameEn: e.currentTarget.value })} />
            <TextInput label={t('staffPage.email')} type="email" dir="ltr" required value={v.email} onChange={(e) => setV({ ...v, email: e.currentTarget.value })} />
            <TextInput
              label={t('student.field.phone')}
              dir="ltr"
              placeholder="05XXXXXXXX"
              value={v.phone}
              error={phoneOk ? undefined : t('student.invalidPhone')}
              onChange={(e) => setV({ ...v, phone: e.currentTarget.value })}
            />
            <RoleSelect roles={options.data?.roles ?? []} value={roleId} onChange={setRoleId} />
            <PlaceSelect campuses={options.data?.campuses ?? []} value={campus} onChange={setCampus} />
          </SimpleGrid>
          <ErrorAlert error={error ?? options.error} />
          <Group>
            <Button onClick={save} loading={busy} disabled={!valid}>
              {t('staffPage.invite')}
            </Button>
          </Group>
        </Stack>
      </Modal>
    </>
  );
}

/** موظفو المدرسة ومعلموها بأدوارهم، ودعوة موظف بدور. */
export function StaffPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const nameOf = useRoleName();
  const staff = useLoad(() => unwrap(staffApi.core.GET('/staff')), []);
  const campuses = useLoad(() => (isGroup(me) ? Promise.resolve([]) : loadCampuses()), [me]);
  const placeOf = (id: string | null) => localized(campuses.data?.find((c) => c.id === id)?.name, locale);
  const [invited, setInvited] = useState<string>();
  return (
    <>
      <PageHeader
        title={t('staffPage.title')}
        actions={
          me.permissions.includes('core.users.invite') && <Invite
            onDone={(email) => {
              setInvited(email);
              staff.reload();
            }}
          />
        }
      />
      {invited && (
        <Alert variant="light" color="teal" withCloseButton onClose={() => setInvited(undefined)}>
          {t('staffPage.invited', { email: invited })}
        </Alert>
      )}
      <Card>
        <LoadState loaded={staff}>
          {(rows) =>
            rows.length === 0 ? (
              <Text p="lg" c="dimmed">
                {t('staffPage.empty')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={640}>
                <Table verticalSpacing="sm" horizontalSpacing="md">
                  <Table.Thead bg={tokens.color.surfaceMuted}>
                    <Table.Tr>
                      <Table.Th>{t('staffPage.name')}</Table.Th>
                      <Table.Th>{t('staffPage.email')}</Table.Th>
                      <Table.Th>{t('staffPage.role')}</Table.Th>
                      <Table.Th>{t('staffPage.status')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {rows.map((m) => (
                      <Table.Tr key={m.profile_id}>
                        <Table.Td>
                          <Anchor component={Link} to={`/staff/${m.profile_id}`} fw={600}>
                            {localized(m.display_name, locale)}
                          </Anchor>
                        </Table.Td>
                        <Table.Td>
                          <Ltr>{m.email ?? '—'}</Ltr>
                        </Table.Td>
                        <Table.Td>
                          <Group gap={6}>
                            {m.roles.map((r) => (
                              <Badge key={`${r.code}-${r.campus_id ?? ''}`} variant="light" color={r.campus_id ? 'blue' : 'gray'} radius="sm" tt="none">
                                {nameOf(r)}
                                {r.campus_id && ` · ${placeOf(r.campus_id)}`}
                              </Badge>
                            ))}
                          </Group>
                        </Table.Td>
                        <Table.Td>
                          <StatusBadge status={m.status} prefix="profileStatus" />
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )
          }
        </LoadState>
      </Card>
    </>
  );
}
