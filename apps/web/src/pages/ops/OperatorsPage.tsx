import { Badge, Button, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { opsApi, unwrap, type CoreModel } from '../../api/client';
import { LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { ReportTable } from '../staff/reports/parts';
import { Card, formatDate, Ltr, PageHeader } from '../staff/ui';
import { ActionModal } from './billing/ActionModal';

type Operator = CoreModel<'OperatorItem'>;

/** من يدخل هذه اللوحة. لا أحد يوقف نفسه، فيبقى واحد على الأقل. */
export function OperatorsPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(opsApi.core.GET('/ops/operators')), []);
  const [changed, setChanged] = useState<Operator[]>();
  const [inviting, setInviting] = useState(false);
  const [stopping, setStopping] = useState<Operator>();
  return (
    <>
      <PageHeader title={t('ops.nav.operators')} subtitle={t('ops.operators.subtitle')} actions={<Button onClick={() => setInviting(true)}>{t('ops.operators.invite')}</Button>} />
      <Card>
        <LoadState loaded={loaded}>
          {(first) => (
            <ReportTable<Operator>
              rows={changed ?? first}
              keyOf={(o) => o.person_id}
              empty=""
              minWidth={560}
              columns={[
                {
                  title: t('ops.create.adminName'),
                  cell: (o) => (
                    <>
                      <Text fw={600}>{localized(o.name, locale)}</Text>
                      <Text fz="xs" c="dimmed">
                        <Ltr>{o.email}</Ltr>
                      </Text>
                    </>
                  ),
                },
                {
                  title: t('ops.operators.state'),
                  cell: (o) => (
                    <Badge variant="light" radius="sm" tt="none" color={o.status === 'active' ? 'teal' : 'yellow'}>
                      {t(`ops.admin.${o.status}`, { defaultValue: o.status })}
                    </Badge>
                  ),
                },
                { title: t('ops.operators.since'), cell: (o) => formatDate(o.since, locale) },
                {
                  title: '',
                  cell: (o) =>
                    o.self ? (
                      <Text fz="sm" c="dimmed">
                        {t('ops.operators.you')}
                      </Text>
                    ) : (
                      <Button size="compact-sm" variant="subtle" color="red" onClick={() => setStopping(o)}>
                        {t('ops.operators.stop')}
                      </Button>
                    ),
                },
              ]}
            />
          )}
        </LoadState>
      </Card>
      {inviting && (
        <ActionModal
          title={t('ops.operators.invite')}
          text={t('ops.operators.inviteHint')}
          action={t('ops.operators.send')}
          fields={[
            { name: 'name', label: t('ops.create.adminName') },
            { name: 'email', label: t('ops.create.adminEmail'), dir: 'ltr' },
          ]}
          onSubmit={async (v) => setChanged(await unwrap(opsApi.core.POST('/ops/operators', { body: { email: v.email!.trim(), name: { ar: v.name!.trim(), en: null }, locale } })))}
          onClose={() => setInviting(false)}
        />
      )}
      {stopping && (
        <ActionModal
          title={t('ops.operators.stopAsk', { name: localized(stopping.name, locale) })}
          text={t('ops.operators.stopHint')}
          action={t('ops.operators.stop')}
          danger
          fields={[]}
          onSubmit={async () => setChanged(await unwrap(opsApi.core.POST('/ops/operators/{personId}/revoke', { params: { path: { personId: stopping.person_id } } })))}
          onClose={() => setStopping(undefined)}
        />
      )}
    </>
  );
}
