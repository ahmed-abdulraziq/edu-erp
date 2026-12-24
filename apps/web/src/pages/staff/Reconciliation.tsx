import { Alert, Anchor, Badge, Button, Group, Modal, Stack, Table, Text } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { money, timeOf } from './money';
import { PayerSearch } from './PayerSearch';
import { Figure, Figures } from './reports/parts';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr } from './ui';

type Status = SisModel<'ReconciliationStatus'>;
type Difference = SisModel<'Difference'>;
type Day = SisModel<'GatewayDay'>;

const byAccount = ['guardian_balance', 'credit_not_applied'];
const recordable = ['gateway_payment_unrecorded', 'gateway_refund_unrecorded'];
const atGateway = ['receipt_not_at_gateway', 'refund_not_at_gateway', 'gateway_amount'];

/** آخر مطابقة يومية وفروقها. ما عند البوابة وليس عندنا يُسجَّل من هنا، وما عداه خلل يُعرف سببه أولًا فلا زر له. */
export function Reconciliation() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const manages = can(me, 'sis.fees', 'sis.fees.manage');
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/reconciliation')), []);
  const [fresh, setFresh] = useState<Status>();
  const [recording, setRecording] = useState<Difference>();
  const [recorded, setRecorded] = useState(false);
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const start = async () => {
    setBusy(true);
    setRecorded(false);
    setError(undefined);
    try {
      setFresh(await unwrap(staffApi.sis.POST('/fees/reconciliation')));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const subject = (d: Difference) =>
    byAccount.includes(d.kind) ? (
      <Anchor component={Link} to={`/collect?guardian=${d.subject}`} size="sm">
        {d.guardian ? localized(d.guardian, locale) : t('recon.account')}
      </Anchor>
    ) : (
      <>
        <Ltr>{d.kind === 'till_total' ? d.detail : d.subject}</Ltr>
        {d.guardian && (
          <Text fz="xs" c="dimmed">
            {localized(d.guardian, locale)}
          </Text>
        )}
      </>
    );
  return (
    <LoadState loaded={loaded}>
      {(first) => {
        const { last, days } = fresh ?? first;
        return (
          <>
            {days[0] && <LastDay day={days[0]} />}
            <Card>
              <CardTitle
                actions={
                  <Group gap="sm">
                    {last && (
                      <Badge variant="light" radius="sm" size="lg" color={last.difference_count === 0 ? 'teal' : 'red'} data-testid="recon-state">
                        {last.difference_count === 0 ? t('recon.clean') : t('recon.found', { count: String(last.difference_count) })}
                      </Badge>
                    )}
                    {manages && (
                      <Button variant="default" size="compact-md" loading={busy} onClick={start}>
                        {t('recon.run')}
                      </Button>
                    )}
                  </Group>
                }
              >
                {t('recon.title')}
              </CardTitle>
              <Stack p="lg" gap="xs">
                <ErrorAlert error={error} />
                {recorded && (
                  <Alert color="teal" variant="light" role="status">
                    {t('recon.recorded')}
                  </Alert>
                )}
                {last ? (
                  <Text c="dimmed" fz="sm">
                    {t('recon.summary', { date: formatDate(last.finished_at, locale), time: isolate(timeOf(last.finished_at)), guardians: String(last.guardians), documents: String(last.documents) })}
                    {last.gateway_payments !== null && ` · ${t('recon.gateway', { count: String(last.gateway_payments) })}`}
                  </Text>
                ) : (
                  <Text c="dimmed">{t('recon.never')}</Text>
                )}
                {last && last.differences.length > 0 && (
                  <Table.ScrollContainer minWidth={720}>
                    <Table verticalSpacing="sm">
                      <Table.Thead>
                        <Table.Tr>
                          <Table.Th>{t('recon.kind')}</Table.Th>
                          <Table.Th>{t('recon.subject')}</Table.Th>
                          <Table.Th ta="end">{t('recon.expected')}</Table.Th>
                          <Table.Th ta="end">{t('recon.actual')}</Table.Th>
                          <Table.Th />
                        </Table.Tr>
                      </Table.Thead>
                      <Table.Tbody>
                        {last.differences.map((d) => (
                          <Table.Tr key={`${d.kind}-${d.subject}`}>
                            <Table.Td>{t(`recon.kind.${d.kind}`)}</Table.Td>
                            <Table.Td>{subject(d)}</Table.Td>
                            <Table.Td ta="end">{d.expected === null ? '—' : money(d.expected)}</Table.Td>
                            <Table.Td ta="end">{d.actual === null ? '—' : money(d.actual)}</Table.Td>
                            <Table.Td ta="end">
                              {manages && recordable.includes(d.kind) && (
                                <Button size="compact-sm" onClick={() => setRecording(d)} aria-label={`${t('recon.record')} ${d.subject}`}>
                                  {t('recon.record')}
                                </Button>
                              )}
                              {atGateway.includes(d.kind) && (
                                <Text fz="xs" c="dimmed">
                                  {t('recon.checkGateway')}
                                </Text>
                              )}
                            </Table.Td>
                          </Table.Tr>
                        ))}
                      </Table.Tbody>
                    </Table>
                  </Table.ScrollContainer>
                )}
              </Stack>
            </Card>
            {days.length > 0 && <Days days={days} />}
            {recording && <Record difference={recording} onClose={() => setRecording(undefined)} onDone={(s) => (setFresh(s), setRecording(undefined), setRecorded(true))} />}
          </>
        );
      }}
    </LoadState>
  );
}

function LastDay({ day }: { day: Day }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const on = formatDate(day.day, locale);
  return (
    <Figures>
      <Figure testId="recon-their" label={t('recon.their', { day: on })} value={money(day.their_amount)} note={t('recon.theirNote', { count: String(day.their_payments), sadad: String(day.sadad_payments) })} />
      <Figure testId="recon-our" label={t('recon.our', { day: on })} value={money(day.our_amount)} note={t('recon.ourNote', { count: String(day.our_payments) })} />
      <Figure label={t('recon.refunded', { day: on })} value={money(day.their_refunded)} note={day.their_refunded === day.our_refunded ? t('recon.refunded.match') : t('recon.refunded.differ', { amount: money(day.our_refunded) })} />
    </Figures>
  );
}

function Days({ days }: { days: Day[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card>
      <CardTitle>{t('recon.days')}</CardTitle>
      <Table.ScrollContainer minWidth={640}>
        <Table verticalSpacing="sm" horizontalSpacing="lg">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('recon.day')}</Table.Th>
              <Table.Th ta="end">{t('recon.payments')}</Table.Th>
              <Table.Th ta="end">{t('recon.amount')}</Table.Th>
              <Table.Th ta="end">{t('recon.refunds')}</Table.Th>
              <Table.Th ta="end">{t('recon.amount')}</Table.Th>
              <Table.Th>{t('recon.result')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {days.map((d) => (
              <Table.Tr key={d.day}>
                <Table.Td>{formatDate(d.day, locale)}</Table.Td>
                <Table.Td ta="end">{d.their_payments}</Table.Td>
                <Table.Td ta="end">{money(d.their_amount)}</Table.Td>
                <Table.Td ta="end">{d.their_refunds}</Table.Td>
                <Table.Td ta="end">{money(d.their_refunded)}</Table.Td>
                <Table.Td>
                  <Badge variant="light" radius="sm" color={d.matches ? 'teal' : 'red'}>
                    {t(d.matches ? 'recon.clean' : 'recon.dayDiffers')}
                  </Badge>
                </Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
    </Card>
  );
}

/** «سجّلها»: رد جرى من لوحة البوابة معروف صاحبه، والدفعة المجهولة يختار الموظف صاحبها. والمبلغ من البوابة لا منه. */
function Record({ difference: d, onClose, onDone }: { difference: Difference; onClose: () => void; onDone: (s: Status) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const refund = d.kind === 'gateway_refund_unrecorded';
  const [guardian, setGuardian] = useState<string | null>(null);
  const picked = useLoad(() => (guardian ? unwrap(staffApi.sis.GET('/fees/accounts/{guardianId}', { params: { path: { guardianId: guardian } } })) : Promise.resolve(null)), [guardian]);
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const record = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const reference = refund ? d.detail! : d.subject;
      onDone(await unwrap(staffApi.sis.POST('/fees/reconciliation/gateway-payments/{reference}/record', { params: { path: { reference } }, body: { guardian_id: refund ? null : guardian, invoice_id: null } })));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Modal opened onClose={onClose} title={t('recon.recordTitle')} size="lg">
      <Stack>
        <Text lh={1.8}>
          {refund ? t('recon.recordRefund', { amount: money((d.expected ?? 0) - (d.actual ?? 0)), receipt: isolate(d.subject) }) : t('recon.recordPayment', { amount: money(d.expected ?? 0) })}
        </Text>
        {!refund && <PayerSearch onPick={setGuardian} />}
        {picked.data && <Text fw={600}>{t('recon.recordFor', { name: localized(picked.data.guardian, locale) })}</Text>}
        <ErrorAlert error={error ?? picked.error} />
        <Group>
          <Button loading={busy} disabled={!refund && !picked.data} onClick={record}>
            {t('recon.record')}
          </Button>
          <Button variant="default" onClick={onClose}>
            {t('action.cancel')}
          </Button>
        </Group>
      </Stack>
    </Modal>
  );
}
