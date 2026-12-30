import { Badge, Button, Text, UnstyledButton } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { localized } from '../../../i18n';
import { Card, CardTitle, PageHeader } from '../ui';
import { RoleEditor, type RoleDraft } from './RoleEditor';
import './roles.css';
import { useRoleName, type Permission, type Role } from './shared';

const originColor: Record<string, string> = { system: 'gray', group: 'blue', school: 'teal' };

/** أدوار المدرسة: الأساسية ثابتة وتُنسخ، وأدوارها تُعدَّل، وما وصل من المجموعة يصير لها إن عدّلته. */
export function RolesPage() {
  const { t } = useTranslation();
  const loaded = useLoad(async () => {
    const [roles, permissions] = await Promise.all([unwrap(staffApi.core.GET('/roles')), unwrap(staffApi.core.GET('/permissions'))]);
    return { roles, permissions };
  }, []);
  return (
    <>
      <PageHeader title={t('nav.roles')} subtitle={t('roles.subtitle')} />
      <LoadState loaded={loaded}>{(data) => <Roles {...data} reload={loaded.reload} />}</LoadState>
    </>
  );
}

function Roles({ roles, permissions, reload }: { roles: Role[]; permissions: Permission[]; reload: () => void }) {
  const { t } = useTranslation();
  const nameOf = useRoleName();
  const [picked, setPicked] = useState<string>();
  const [fresh, setFresh] = useState<RoleDraft>();
  const [saved, setSaved] = useState<string>();
  const current = fresh ? undefined : (roles.find((r) => r.id === picked) ?? roles[0]);
  const open = (id: string | undefined, draft?: RoleDraft) => {
    setPicked(id);
    setFresh(draft);
    setSaved(undefined);
  };
  const save = async (draft: RoleDraft) => {
    const role = await unwrap(
      current
        ? staffApi.core.PUT('/roles/{roleId}', { params: { path: { roleId: current.id } }, body: { ...draft, version: current.version } })
        : staffApi.core.POST('/roles', { body: { ...draft, version: null } }),
    );
    open(role.id);
    setSaved(role.id);
    reload();
  };
  // المنسوخ ما عند الناسخ وحده: لا يمنح ما ليس عنده
  const mine = (codes: string[]) => codes.filter((c) => permissions.find((p) => p.code === c)?.grantable);
  const copy = (role: Role) =>
    open(undefined, { name: { ar: t('roles.copyOf', { name: localized(role.name, 'ar') }), en: role.name.en ? `${role.name.en} (copy)` : null }, permissions: mine(role.permissions) });
  const outside = (role: Role) => role.permissions.some((c) => permissions.find((p) => p.code === c)?.grantable === false);
  return (
    <div className="roles">
      <Card>
        <CardTitle
          actions={
            <Button size="sm" variant="default" onClick={() => open(undefined, { name: { ar: '', en: null }, permissions: [] })}>
              {t('roles.new')}
            </Button>
          }
        >
          {t('nav.roles')}
        </CardTitle>
        <nav aria-label={t('nav.roles')}>
          {fresh && (
            <UnstyledButton className="roles-item" aria-current="page">
              <Text fw={600}>{fresh.name.ar || t('roles.new')}</Text>
            </UnstyledButton>
          )}
          {roles.map((r) => (
            <UnstyledButton key={r.id} className="roles-item" aria-current={r === current ? 'page' : undefined} onClick={() => open(r.id)}>
              <span>
                <Text span display="block" fw={600}>
                  {nameOf(r)}
                </Text>
                <Text span display="block" fz="xs" c="dimmed">
                  {t(`roles.origin.${r.origin}${r.detached ? 'Detached' : ''}`)} · {t('roles.members', { count: String(r.members) })}
                </Text>
              </span>
              <Badge variant="light" radius="sm" tt="none" color={originColor[r.origin]}>
                {t(`roles.tag.${r.origin}`)}
              </Badge>
            </UnstyledButton>
          ))}
        </nav>
      </Card>
      {fresh ? (
        <RoleEditor key="new" start={fresh} all={permissions} note={t('roles.rule')} onSave={save} />
      ) : (
        current && (
          <RoleEditor
            key={`${current.id}.${current.version}`}
            start={{ name: current.origin === 'system' ? { ar: nameOf(current), en: current.name.en } : current.name, permissions: current.permissions }}
            all={permissions}
            saved={saved === current.id}
            fixed={current.origin === 'system' || outside(current)}
            note={
              current.origin === 'system'
                ? t('roles.systemNote')
                : outside(current)
                  ? t('roles.outsideNote')
                  : `${t('roles.applies', { count: String(current.members) })} ${t(current.origin === 'group' && !current.detached ? 'roles.groupNote' : 'roles.rule')}`
            }
            onCopy={() => copy(current)}
            onSave={current.origin === 'system' || outside(current) ? undefined : save}
            onDelete={
              current.origin === 'school' && current.members === 0
                ? async () => {
                    await unwrap(staffApi.core.DELETE('/roles/{roleId}', { params: { path: { roleId: current.id } } }));
                    open(undefined);
                    reload();
                  }
                : undefined
            }
          />
        )
      )}
    </div>
  );
}
