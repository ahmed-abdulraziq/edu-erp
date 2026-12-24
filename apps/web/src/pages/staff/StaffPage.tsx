import { Alert, Badge, Button, Group, Modal, Select, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { normalizePhone } from '../ops/provision';
import { Card, Ltr, PageHeader, StatusBadge } from './ui';

const roles = ['registrar', 'accountant', 'cashier', 'teacher', 'deputy', 'school_admin'] as const;
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function Invite({ onDone }: { onDone: (email: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [opened, { open, close }] = useDisclosure();
  const [v, setV] = useState({ nameAr: '', nameEn: '', email: '', phone: '', role: 'registrar' });
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const phoneOk = !v.phone.trim() || normalizePhone(v.phone) !== null;
  const valid = v.nameAr.trim() && emailPattern.test(v.email.trim()) && phoneOk;
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(
        staffApi.core.POST('/staff/invitations', {
          body: {
            email: v.email.trim(),
            display_name: { ar: v.nameAr.trim(), en: v.nameEn.trim() || null },
            role: v.role,
            kind: v.role === 'teacher' ? 'teacher' : 'staff',
            campus_id: null,
            locale,
            phone: v.phone.trim() ? normalizePhone(v.phone) : null,
          },
        }),
      );
      onDone(v.email.trim());
      setV({ nameAr: '', nameEn: '', email: '', phone: '', role: v.role });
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
            <Select
              label={t('staffPage.role')}
              data={roles.map((r) => ({ value: r, label: t(`role.${r}`) }))}
              value={v.role}
              onChange={(r) => r && setV({ ...v, role: r })}
              allowDeselect={false}
            />
          </SimpleGrid>
          <ErrorAlert error={error} />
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
  const staff = useLoad(() => unwrap(staffApi.core.GET('/staff')), []);
  const [invited, setInvited] = useState<string>();
  return (
    <>
      <PageHeader
        title={t('staffPage.title')}
        actions={
          <Invite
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
                        <Table.Td fw={600}>{localized(m.display_name, locale)}</Table.Td>
                        <Table.Td>
                          <Ltr>{m.email ?? '—'}</Ltr>
                        </Table.Td>
                        <Table.Td>
                          <Group gap={6}>
                            {m.roles.map((r) => (
                              <Badge key={`${r.code}-${r.campus_id ?? ''}`} variant="light" color="gray" radius="sm">
                                {t(`role.${r.code}`, { defaultValue: localized(r.name, locale) })}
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
