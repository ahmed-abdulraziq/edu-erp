import { Alert, Badge, Button, Grid, List, Stack, Text, TextInput } from '@mantine/core';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useParams } from 'react-router';
import { opsApi, unwrap, type CoreModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openFile } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { timeOf } from '../../staff/money';
import { Row } from '../../staff/subscription/shared';
import { Card, CardTitle, formatDate, Ltr, PageHeader } from '../../staff/ui';
import { ActionModal } from './ActionModal';

type View = CoreModel<'DeletionView'>;
const color: Record<string, string> = { requested: 'yellow', approved: 'orange', products_done: 'orange', done: 'gray' };

export function DeletionPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { tenantId = '' } = useParams();
  const params = { path: { tenantId } };
  const loaded = useLoad(() => unwrap(opsApi.core.GET('/ops/schools/{tenantId}/deletion', { params })), [tenantId]);
  const status = loaded.data?.request?.status;
  const running = status === 'approved' || status === 'products_done';
  const { reload } = loaded;
  useEffect(() => {
    if (!running) return;
    const timer = setInterval(reload, 4000);
    return () => clearInterval(timer);
  }, [running, reload]);

  return (
    <LoadState loaded={loaded}>
      {(view) => (
        <>
          <PageHeader
            title={t('ops.delete.title')}
            subtitle={`${localized(view.school, locale)}${view.retention_ends_on ? ` · ${t(view.blocked === 'retention' ? 'ops.delete.retentionEnds' : 'ops.delete.retentionEnded', { date: formatDate(view.retention_ends_on, locale) })}` : ''}`}
            actions={
              status && (
                <Badge size="lg" radius="sm" variant="light" color={color[status] ?? 'gray'} tt="none" data-testid="deletion-status">
                  {t(`ops.delete.status.${status}`)}
                </Badge>
              )
            }
          />
          <Grid gap="lg">
            <Grid.Col span={{ base: 12, md: 7 }}>
              <What view={view} />
            </Grid.Col>
            <Grid.Col span={{ base: 12, md: 5 }}>
              <Approvals key={`${status}${view.request?.requested.at}`} view={view} tenantId={tenantId} onChanged={reload} />
            </Grid.Col>
          </Grid>
        </>
      )}
    </LoadState>
  );
}

function What({ view }: { view: View }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { request } = view;
  const done = request?.status === 'done';
  const count = (n: number) => n.toLocaleString('en-US');
  return (
    <Card>
      <CardTitle>{t(done ? 'ops.delete.was' : 'ops.delete.will')}</CardTitle>
      <Stack p="lg" gap="lg">
        {done && request ? (
          <div>
            <Row label={t('ops.delete.students')} value={count(request.students)} />
            <Row label={t('ops.delete.people')} value={count(request.people)} />
            <Row label={t('ops.delete.files')} value={count(request.files)} />
            <Row label={t('ops.delete.rows')} value={count(request.rows)} />
          </div>
        ) : (
          <List spacing="xs" fz="sm">
            {['students', 'people', 'files', 'money'].map((k) => (
              <List.Item key={k}>{t(`ops.delete.will.${k}`)}</List.Item>
            ))}
          </List>
        )}
        <div>
          <Text fw={700} mb="xs">
            {t('ops.delete.stays')}
          </Text>
          <List spacing="xs" fz="sm">
            <List.Item>
              {request?.archived_documents != null && request.archive_until
                ? t('ops.delete.archive', { count: count(request.archived_documents), date: formatDate(request.archive_until, locale) })
                : t('ops.delete.stays.invoices')}
            </List.Item>
            <List.Item>{t('ops.delete.stays.ours')}</List.Item>
            <List.Item>{t('ops.delete.stays.backups')}</List.Item>
          </List>
        </div>
      </Stack>
    </Card>
  );
}

function Approvals({ view, tenantId, onChanged }: { view: View; tenantId: string; onChanged: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const [rejecting, setRejecting] = useState(false);
  const { request, blocked } = view;
  const params = { path: { tenantId } };
  const run = async (work: () => Promise<unknown>) => {
    setBusy(true);
    setError(undefined);
    try {
      await work();
      onChanged();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const when = (step: CoreModel<'DeletionStep'>) => `${localized(step.by, locale)} · ${formatDate(step.at, locale)} ${timeOf(step.at)}`;
  const typed = code.trim() === view.short_code;
  const confirm = (
    <TextInput
      label={t('ops.delete.type')}
      description={<Ltr>{view.short_code}</Ltr>}
      dir="ltr"
      autoComplete="off"
      value={code}
      onChange={(e) => setCode(e.currentTarget.value)}
    />
  );
  const certificate = () =>
    openFile(unwrap(opsApi.core.GET('/ops/schools/{tenantId}/deletion/certificate', { params, parseAs: 'blob' })) as unknown as Promise<Blob>, `${request?.certificate_number}.pdf`).catch(setError);

  return (
    <Card>
      <CardTitle>{t('ops.delete.two')}</CardTitle>
      <Stack p="lg">
        <Text fz="sm" c="dimmed" lh={1.7}>
          {t('ops.delete.twoHint')}
        </Text>
        {request && (
          <div>
            <Row label={t('ops.delete.requested')} value={when(request.requested)} />
            <Row label={t('ops.delete.approved')} value={request.approved ? when(request.approved) : t(request.mine ? 'ops.delete.waitsOther' : 'ops.delete.waitsYou')} />
            {request.completed_at && <Row label={t('ops.delete.completed')} value={`${formatDate(request.completed_at, locale)} ${timeOf(request.completed_at)}`} />}
            {request.certificate_number && <Row label={t('ops.delete.certificate')} value={<Ltr>{request.certificate_number}</Ltr>} strong />}
          </div>
        )}
        {blocked && !request && (
          <Alert variant="light" color="yellow" role="status">
            {t(`ops.delete.blocked.${blocked}`, { date: formatDate(view.retention_ends_on, locale) })}
          </Alert>
        )}
        {!request && !blocked && (
          <>
            {confirm}
            <ErrorAlert error={error} />
            <Button color="red" loading={busy} disabled={!typed} onClick={() => run(() => unwrap(opsApi.core.POST('/ops/schools/{tenantId}/deletion', { params, body: { short_code: code.trim() } })))}>
              {t('ops.delete.request')}
            </Button>
          </>
        )}
        {request?.status === 'requested' && (
          <>
            {!request.mine && confirm}
            <ErrorAlert error={error} />
            {!request.mine && (
              <Button color="red" loading={busy} disabled={!typed} onClick={() => run(() => unwrap(opsApi.core.POST('/ops/schools/{tenantId}/deletion/approve', { params, body: { short_code: code.trim() } })))}>
                {t('ops.delete.approve')}
              </Button>
            )}
            <Button variant="default" onClick={() => setRejecting(true)}>
              {t(request.mine ? 'ops.delete.withdraw' : 'ops.delete.reject')}
            </Button>
          </>
        )}
        {(request?.status === 'approved' || request?.status === 'products_done') && (
          <Alert variant="light" role="status">
            {t('ops.delete.running')}
          </Alert>
        )}
        {request?.status === 'done' && (
          <>
            <ErrorAlert error={error} />
            <Button onClick={certificate}>{t('ops.delete.openCertificate')}</Button>
          </>
        )}
      </Stack>
      {rejecting && (
        <ActionModal
          title={t(request?.mine ? 'ops.delete.withdraw' : 'ops.delete.reject')}
          action={t('ops.delete.confirmReject')}
          fields={[{ name: 'reason', label: t('ops.reason') }]}
          onSubmit={async (v) => {
            await unwrap(opsApi.core.POST('/ops/schools/{tenantId}/deletion/reject', { params, body: { reason: v.reason! } }));
            onChanged();
          }}
          onClose={() => setRejecting(false)}
        />
      )}
    </Card>
  );
}
