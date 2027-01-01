import { Alert, Anchor, Badge, Button, Group, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { ReportBadge } from './InvoicesPage';
import { money, timeOf } from './money';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, PageHeader } from './ui';

type Rejection = SisModel<'DocumentRejection'>;

/** مستند رفضته الهيئة: لماذا، وما الذي يُصحَّح وأين، ثم إعادة إرساله بأرقامه ومبالغه نفسها. */
export function RejectedDocumentPage() {
  const { t } = useTranslation();
  const { documentId = '' } = useParams();
  const loaded = useLoad(
    () => unwrap(staffApi.sis.GET('/fees/documents/{documentId}/rejection', { params: { path: { documentId } } })).catch((e: unknown) => {
      if (e instanceof ApiError && e.code === 'document_not_rejected') return null;
      throw e;
    }),
    [documentId],
  );
  return <LoadState loaded={loaded}>{(r) => (r ? <Detail key={r.id} rejection={r} /> : <Text c="dimmed">{t('rejected.gone')}</Text>)}</LoadState>;
}

function Detail({ rejection: r }: { rejection: Rejection }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [sent, setSent] = useState(false);
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const students = [...new Map(r.fields.filter((f) => f.student_id).map((f) => [f.student_id!, localized(f.student, locale)]))];
  const resend = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(staffApi.sis.POST('/fees/documents/{documentId}/resubmit', { params: { path: { documentId: r.id } } }));
      setSent(true);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const value = (text: string | null) => (text ? <bdi>{text}</bdi> : t('rejected.empty'));
  return (
    <>
      <div>
        <Anchor component={Link} to={`/invoices/${r.invoice_id}`} fz="sm">
          {t('rejected.toInvoice', { number: isolate(r.invoice_number) })}
        </Anchor>
        <PageHeader
          title={t(`rejected.title.${r.kind}`)}
          subtitle={`${isolate(r.number)} · ${localized(r.guardian, locale)} · ${t('money.sar', { amount: money(r.total) })}`}
          actions={
            !sent && (
              <Badge size="lg" radius="sm" variant="light" color="red">
                {t('rejected.badge')}
              </Badge>
            )
          }
        />
      </div>
      {sent && (
        <Alert color="teal" variant="light" role="status">
          {t('rejected.sentAgain')}
        </Alert>
      )}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 16, alignItems: 'flex-start' }}>
        <Stack gap="md" style={{ flex: '2 1 560px', minWidth: 0 }}>
          <Card>
            <CardTitle>{t('rejected.why')}</CardTitle>
            <Stack p="lg" gap="xs">
              <Text fz="sm" c="dimmed">
                {t('rejected.whyHint')}
              </Text>
              <ul style={{ margin: 0, paddingInlineStart: 18, lineHeight: 1.9 }}>
                {r.errors.map((e) => (
                  <li key={e}>
                    <bdi>{e}</bdi>
                  </li>
                ))}
              </ul>
            </Stack>
          </Card>
          <Card>
            <CardTitle>{t('rejected.compare')}</CardTitle>
            <Text px="lg" pt="md" fz="sm" c="dimmed">
              {t('rejected.compareHint')}
            </Text>
            <Table.ScrollContainer minWidth={560}>
              <Table verticalSpacing="sm" horizontalSpacing="lg">
                <Table.Thead>
                  <Table.Tr>
                    <Table.Th>{t('rejected.field')}</Table.Th>
                    <Table.Th>{t('rejected.sent')}</Table.Th>
                    <Table.Th>{t('rejected.now')}</Table.Th>
                  </Table.Tr>
                </Table.Thead>
                <Table.Tbody>
                  {r.fields.map((f) => (
                    <Table.Tr key={`${f.field}-${f.student_id}`}>
                      <Table.Td>{t(`rejected.field.${f.field}`, { name: localized(f.student, locale) })}</Table.Td>
                      <Table.Td c={f.changed ? 'red' : 'dimmed'}>{value(f.sent)}</Table.Td>
                      <Table.Td fw={f.changed ? 700 : 400}>
                        {value(f.now)}{' '}
                        {f.changed && (
                          <Badge variant="light" radius="sm" color="teal">
                            {t('rejected.changed')}
                          </Badge>
                        )}
                      </Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </Table.ScrollContainer>
            {!sent && (
              <Group p="lg" gap="sm">
                {students.map(([id, name]) => (
                  <Button key={id} component={Link} to={`/students/${id}`} variant="default">
                    {t('rejected.student', { name })}
                  </Button>
                ))}
                <Button component={Link} to="/fees?tab=einvoice" variant="default">
                  {t('rejected.seller')}
                </Button>
              </Group>
            )}
          </Card>
        </Stack>
        <Stack gap="md" style={{ flex: '1 1 300px', minWidth: 0 }}>
          {!sent && can(me, 'sis.fees', 'sis.fees.issue') && (
            <Card p="lg">
              <Stack gap="sm">
                <Text fw={700}>{t('rejected.resend')}</Text>
                <Text fz="sm" c="dimmed" lh={1.7}>
                  {t('rejected.resendHint')}
                </Text>
                {r.problem ? (
                  <ErrorAlert error={new ApiError(409, r.problem)} />
                ) : (
                  !r.fields.some((f) => f.changed) && (
                    <Text fz="sm" c="orange.8">
                      {t('rejected.same')}
                    </Text>
                  )
                )}
                <ErrorAlert error={error} />
                <Button loading={busy} disabled={!!r.problem} onClick={resend}>
                  {t('rejected.resendButton')}
                </Button>
              </Stack>
            </Card>
          )}
          <Card p="lg">
            <Stack gap="sm">
              <Text fw={700}>{t('rejected.amount')}</Text>
              <Text fz="sm" c="dimmed" lh={1.7}>
                {t('rejected.amountHint')}
              </Text>
              <Button component={Link} to={`/invoices/${r.invoice_id}`} variant="default">
                {t('rejected.toInvoice', { number: isolate(r.invoice_number) })}
              </Button>
            </Stack>
          </Card>
          <Card p="lg">
            <Text fw={700} mb="xs">
              {t('rejected.attempts')}
            </Text>
            {r.attempts.map((a) => (
              <Group key={a.uuid} justify="space-between" wrap="nowrap" py={4}>
                <Text fz="sm">{t('rejected.attempt', { counter: String(a.counter), time: `${formatDate(a.signed_at, locale)} ${isolate(timeOf(a.signed_at))}` })}</Text>
                <ReportBadge status={a.status} />
              </Group>
            ))}
          </Card>
        </Stack>
      </div>
    </>
  );
}
