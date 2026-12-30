import { Badge, Button, Text, UnstyledButton } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type CoreModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { Card, CardTitle, PageHeader } from '../ui';
import { RoleEditor, type RoleDraft } from './RoleEditor';
import './roles.css';

type List = CoreModel<'RoleTemplateList'>;

/** قوالب الأدوار: تكتبها المجموعة مرة، وتصل كل مدرسة نسخة. من يُسند الدور ولمن: شأن المدرسة وحدها. */
export function TemplatesPage() {
  const { t } = useTranslation();
  const loaded = useLoad(() => unwrap(staffApi.core.GET('/group/role-templates')), []);
  return (
    <>
      <PageHeader title={t('nav.templates')} subtitle={t('templates.subtitle')} />
      <LoadState loaded={loaded}>{(data) => <Templates first={data} />}</LoadState>
    </>
  );
}

function Templates({ first }: { first: List }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [{ templates, permissions }, setList] = useState(first);
  const [picked, setPicked] = useState<string>();
  const [fresh, setFresh] = useState(first.templates.length === 0);
  const [saved, setSaved] = useState<string>();
  const current = fresh ? undefined : (templates.find((x) => x.id === picked) ?? templates[0]);
  const open = (id?: string) => {
    setPicked(id);
    setFresh(id === undefined);
    setSaved(undefined);
  };
  const save = async (draft: RoleDraft) => {
    const next = await unwrap(
      current
        ? staffApi.core.PUT('/group/role-templates/{templateId}', { params: { path: { templateId: current.id } }, body: { ...draft, version: current.version } })
        : staffApi.core.POST('/group/role-templates', { body: { ...draft, version: null } }),
    );
    const id = current?.id ?? next.templates.find((x) => !templates.some((old) => old.id === x.id))?.id;
    setList(next);
    open(id);
    setSaved(id);
  };
  const remove = async (id: string) => {
    const next = await unwrap(staffApi.core.DELETE('/group/role-templates/{templateId}', { params: { path: { templateId: id } } }));
    setList(next);
    open(next.templates[0]?.id);
  };
  return (
    <div className="roles">
      <Card>
        <CardTitle
          actions={
            <Button size="sm" variant="default" onClick={() => open()}>
              {t('templates.new')}
            </Button>
          }
        >
          {t('nav.templates')}
        </CardTitle>
        <nav aria-label={t('nav.templates')}>
          {templates.length === 0 && (
            <Text p="md" fz="sm" c="dimmed">
              {t('templates.empty')}
            </Text>
          )}
          {templates.map((x) => (
            <UnstyledButton key={x.id} className="roles-item" aria-current={x === current ? 'page' : undefined} onClick={() => open(x.id)}>
              <span>
                <Text span display="block" fw={600}>
                  {localized(x.name, locale)}
                </Text>
                <Text span display="block" fz="xs" c="dimmed">
                  {t('templates.following', { count: String(x.following) })}
                </Text>
              </span>
              {x.detached > 0 && (
                <Badge variant="light" radius="sm" tt="none" color="gray">
                  {t('templates.detached', { count: String(x.detached) })}
                </Badge>
              )}
            </UnstyledButton>
          ))}
        </nav>
      </Card>
      <RoleEditor
        key={current ? `${current.id}.${current.version}` : 'new'}
        start={current ?? { name: { ar: '', en: null }, permissions: [] }}
        all={permissions}
        saved={saved !== undefined && saved === current?.id}
        note={t(current ? 'templates.note' : 'templates.newNote')}
        onSave={save}
        onDelete={current && (() => remove(current.id))}
      />
    </div>
  );
}
