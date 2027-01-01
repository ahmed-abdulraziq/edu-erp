import { Anchor, Button, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';
import { opsApi, unwrap, type CoreModel } from '../../../api/client';
import { LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { ReportTable } from '../../staff/reports/parts';
import { Card, formatDate, Ltr, PageHeader } from '../../staff/ui';
import { ActionModal } from '../billing/ActionModal';

/** مجموعات المدارس، وإنشاء مجموعة. ربط المدارس وعقدها من صفحة المجموعة. */
export function GroupsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const navigate = useNavigate();
  const loaded = useLoad(() => unwrap(opsApi.core.GET('/ops/groups')), []);
  const [creating, setCreating] = useState(false);
  return (
    <>
      <PageHeader title={t('ops.nav.groups')} subtitle={t('ops.groups.subtitle')} actions={<Button onClick={() => setCreating(true)}>{t('ops.groups.new')}</Button>} />
      <Card>
        <LoadState loaded={loaded}>
          {(rows) => (
            <ReportTable<CoreModel<'GroupItem'>>
              rows={rows}
              keyOf={(g) => g.tenant_id}
              empty={t('ops.groups.empty')}
              columns={[
                {
                  title: t('ops.group.name'),
                  cell: (g) => (
                    <>
                      <Anchor component={Link} to={`/ops/groups/${g.tenant_id}`} fw={600}>
                        {localized(g.name, locale)}
                      </Anchor>
                      <Text fz="xs" c="dimmed">
                        <Ltr>{g.short_code}</Ltr>
                      </Text>
                    </>
                  ),
                },
                { title: t('ops.nav.schools'), cell: (g) => g.schools.filter((s) => !s.valid_to).length },
                { title: t('ops.group.admin'), cell: (g) => (g.admins.length > 0 ? g.admins.map((a) => localized(a.name, locale)).join(t('list.separator')) : t('ops.admin.none')) },
                { title: t('ops.col.created'), cell: (g) => formatDate(g.created_at, locale) },
              ]}
            />
          )}
        </LoadState>
      </Card>
      {creating && (
        <ActionModal
          title={t('ops.groups.new')}
          text={t('ops.groups.newHint')}
          action={t('ops.groups.create')}
          fields={[
            { name: 'ar', label: t('ops.create.nameAr') },
            { name: 'en', label: t('ops.create.nameEn'), dir: 'ltr', optional: true },
            { name: 'code', label: t('ops.create.shortCode'), dir: 'ltr', hint: t('ops.create.shortCodeHint') },
          ]}
          onSubmit={async (v) => {
            const made = await unwrap(opsApi.core.POST('/ops/groups', { body: { name: { ar: v.ar!.trim(), en: v.en?.trim() || null }, short_code: v.code!.trim() } }));
            navigate(`/ops/groups/${made.tenant_id}`);
          }}
          onClose={() => setCreating(false)}
        />
      )}
    </>
  );
}
