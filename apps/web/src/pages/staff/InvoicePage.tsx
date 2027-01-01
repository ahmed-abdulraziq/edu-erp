import { Alert, Anchor, Button, Checkbox, Group, Modal, NumberInput, Select, SimpleGrid, Stack, Table, Text, Textarea, TextInput } from '@mantine/core';
import { useClipboard } from '@mantine/hooks';
import { Fragment, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { SadadNumber } from '../../components/SadadNumber';
import { saveFile } from '../../components/download';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { ReportBadge } from './InvoicesPage';
import { money, round2, timeOf } from './money';
import { can, useMe, wholeSchool } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from './ui';

type Invoice = SisModel<'InvoiceDetail'>;
type Line = SisModel<'InvoiceLine'>;
type CreditNote = SisModel<'CreditNoteItem'>;

const sadadMinimum = 100; // حد ميسر
const netOf = (l: Line) => round2(l.amount - l.discount);
const leftOf = (l: Line) => round2(netOf(l) - l.credited_amount);
/** كما في الخادم: ما يكمل السطر يأخذ بقية ضريبته، فلا تبقى هللة. */
const taxOf = (l: Line, amount: number) => (amount === leftOf(l) ? round2(l.tax_amount - l.credited_tax) : round2((amount * l.tax_rate) / 100));

export function InvoicePage() {
  const { invoiceId = '' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/fees/invoices/{invoiceId}', { params: { path: { invoiceId } } })), [invoiceId]);
  const [issued, setIssued] = useState<CreditNote>();
  return <LoadState loaded={loaded}>{(invoice) => <Detail invoice={invoice} issued={issued} onCredited={(n) => (setIssued(n), loaded.reload())} />}</LoadState>;
}

function Detail({ invoice, issued, onCredited }: { invoice: Invoice; issued?: CreditNote; onCredited: (n: CreditNote) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [error, setError] = useState<unknown>();
  const download = async (load: () => Promise<Blob>, name: string) => {
    setError(undefined);
    try {
      saveFile(await load(), name);
    } catch (e) {
      setError(e);
    }
  };
  const row = (label: string, value: number, strong = false) => (
    <Group justify="space-between">
      <Text c={strong ? undefined : 'dimmed'} fw={strong ? 700 : 400}>
        {label}
      </Text>
      <Text fw={strong ? 700 : 500}>{money(value)}</Text>
    </Group>
  );
  return (
    <>
      <div>
        <Anchor component={Link} to="/invoices" fz="sm">
          {t('invoices.title')}
        </Anchor>
        <PageHeader
          title={isolate(invoice.number)}
          subtitle={
            <>
              {localized(invoice.guardian, locale)} · {invoice.is_opening_balance ? t('invoices.openingOne') : invoice.is_final ? t('invoices.final') : t('invoices.installment', { n: String(invoice.installment_seq) })} · {isolate(invoice.year_code)}
            </>
          }
          actions={
            <>
              <Button variant="default" onClick={() => download(() => unwrap(staffApi.sis.GET('/fees/invoices/{invoiceId}/pdf', { params: { path: { invoiceId: invoice.id } }, parseAs: 'blob' })), `${invoice.number}.pdf`)}>
                {t('invoice.pdf')}
              </Button>
              {can(me, 'sis.fees', 'sis.fees.issue') && invoice.lines.some((l) => leftOf(l) > 0) && <IssueCreditNote invoice={invoice} onIssued={onCredited} />}
            </>
          }
        />
      </div>
      <ErrorAlert error={error} />
      {issued && (
        <Alert color="teal" variant="light" role="status">
          {t('creditNote.issued', { number: isolate(issued.number), total: money(issued.total) })}
        </Alert>
      )}
      <SimpleGrid cols={{ base: 1, md: 3 }} style={{ alignItems: 'start' }}>
        <Card p="lg">
          <Stack gap="xs">
            {row(t('money.subtotal'), invoice.subtotal)}
            {row(t('money.discounts'), -invoice.discount || 0)}
            {row(t('money.tax'), invoice.tax)}
            {row(t('money.total'), invoice.total, true)}
          </Stack>
        </Card>
        <Card p="lg">
          <Stack gap="xs">
            {row(t('invoice.credited'), -invoice.credited || 0)}
            {row(t('invoice.paid'), -invoice.paid || 0)}
            {row(t('money.outstanding'), invoice.outstanding, true)}
            <Text fz="sm" c="dimmed">
              {t('invoice.dates', { issued: `${formatDate(invoice.issued_at, locale)} ${isolate(timeOf(invoice.issued_at))}`, due: formatDate(invoice.due_on, locale) })}
            </Text>
            {invoice.outstanding > 0 && can(me, 'sis.fees', 'sis.fees.collect') && <PayLink invoiceId={invoice.id} />}
            {invoice.outstanding >= sadadMinimum && can(me, 'sis.fees', 'sis.fees.collect') && <Sadad invoiceId={invoice.id} />}
          </Stack>
        </Card>
        <Card p="lg">
          <Stack gap="xs">
            <Group justify="space-between">
              <Text fw={700}>{t('invoice.reporting')}</Text>
              <ReportBadge status={invoice.reporting?.status} />
            </Group>
            {invoice.reporting ? (
              <>
                <Text fz="sm" c="dimmed">
                  {t('invoice.counter', { n: String(invoice.reporting.counter) })}
                  {invoice.reporting.submitted_at && ` · ${formatDate(invoice.reporting.submitted_at, locale)} ${isolate(timeOf(invoice.reporting.submitted_at))}`}
                </Text>
                {invoice.reporting.error && (
                  <Text fz="sm" c="red" dir="ltr">
                    {invoice.reporting.error}
                  </Text>
                )}
                <Group>
                  {wholeSchool(me, 'sis.fees.read') && (
                    <Button variant="subtle" size="compact-sm" onClick={() => download(() => unwrap(staffApi.sis.GET('/einvoice/documents/{documentId}/xml', { params: { path: { documentId: invoice.id } }, parseAs: 'blob' })), `${invoice.number}.xml`)}>
                      {t('invoice.xml')}
                    </Button>
                  )}
                  {invoice.reporting.status === 'rejected' && (
                    <Button component={Link} to={`/invoices/rejected/${invoice.id}`} variant="light" color="red" size="compact-sm">
                      {t('rejected.link')}
                    </Button>
                  )}
                </Group>
              </>
            ) : (
              <Text fz="sm" c="dimmed">
                {t('invoice.openingNote')}
              </Text>
            )}
          </Stack>
        </Card>
      </SimpleGrid>

      <Card>
        <CardTitle>{t('invoice.lines')}</CardTitle>
        <Table.ScrollContainer minWidth={760}>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('money.item')}</Table.Th>
                <Table.Th>{t('money.amount')}</Table.Th>
                <Table.Th>{t('money.discount')}</Table.Th>
                <Table.Th>{t('money.tax')}</Table.Th>
                <Table.Th>{t('money.total')}</Table.Th>
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {invoice.students.map((s) => (
                <Fragment key={s.student_id}>
                  <Table.Tr style={{ background: tokens.color.surfaceMuted }}>
                    <Table.Td colSpan={5}>
                      <Anchor component={Link} to={`/students/${s.student_id}`} fw={600}>
                        {localized(s.name, locale)}
                      </Anchor>
                      <Text span fz="sm" c="dimmed">
                        {' · '}
                        <Ltr>{s.number}</Ltr>
                        {s.grade && ` · ${localized(s.grade, locale)}`}
                      </Text>
                    </Table.Td>
                  </Table.Tr>
                  {invoice.lines
                    .filter((l) => l.student_id === s.student_id)
                    .map((l) => (
                      <Table.Tr key={l.id}>
                        <Table.Td>
                          {localized(l.item, locale)}
                          {l.credited_amount > 0 && (
                            <Text fz="xs" c="dimmed">
                              {t('invoice.lineCredited', { amount: money(round2(l.credited_amount + l.credited_tax)) })}
                            </Text>
                          )}
                        </Table.Td>
                        <Table.Td>{money(l.amount)}</Table.Td>
                        <Table.Td>
                          {l.discount > 0 ? money(-l.discount) : '—'}
                          {l.discounts.length > 0 && (
                            <Text fz="xs" c="dimmed">
                              {l.discounts.map((d) => localized(d, locale)).join(t('list.separator'))}
                            </Text>
                          )}
                        </Table.Td>
                        <Table.Td>
                          {money(l.tax_amount)}{' '}
                          <Text span fz="xs" c="dimmed">
                            <Ltr>{`${l.tax_rate}%`}</Ltr>
                          </Text>
                        </Table.Td>
                        <Table.Td fw={600}>{money(l.total)}</Table.Td>
                      </Table.Tr>
                    ))}
                </Fragment>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      </Card>

      {invoice.payments.length > 0 && (
        <Card>
          <CardTitle>{t('invoice.payments')}</CardTitle>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Tbody>
              {invoice.payments.map((p) => (
                <Table.Tr key={p.receipt_number}>
                  <Table.Td fw={600}>
                    <Ltr>{p.receipt_number}</Ltr>
                  </Table.Td>
                  <Table.Td>{t(`method.${p.method}`)}</Table.Td>
                  <Table.Td>{formatDate(p.received_at, locale)}</Table.Td>
                  <Table.Td fw={600}>{money(p.amount)}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Card>
      )}

      {invoice.credit_notes.length > 0 && (
        <Card>
          <CardTitle>{t('invoice.creditNotes')}</CardTitle>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Tbody>
              {invoice.credit_notes.map((n) => (
                <Table.Tr key={n.id}>
                  <Table.Td>
                    <Text fw={600}>
                      <Ltr>{n.number}</Ltr>
                    </Text>
                    <Text fz="sm" c="dimmed">
                      {t(`creditNote.reason.${n.reason_code}`)}
                      {n.note && ` · ${n.note}`}
                    </Text>
                  </Table.Td>
                  <Table.Td>{formatDate(n.issued_at, locale)}</Table.Td>
                  <Table.Td fw={600}>{money(-n.total)}</Table.Td>
                  <Table.Td>
                    <ReportBadge status={n.reporting?.status} />
                    {n.reporting?.status === 'rejected' && (
                      <Anchor component={Link} to={`/invoices/rejected/${n.id}`} fz="sm" display="block">
                        {t('rejected.link')}
                      </Anchor>
                    )}
                  </Table.Td>
                  <Table.Td>
                    <Button
                      variant="subtle"
                      size="compact-sm"
                      aria-label={`${t('invoice.pdf')} ${n.number}`}
                      onClick={() => download(() => unwrap(staffApi.sis.GET('/fees/credit-notes/{creditNoteId}/pdf', { params: { path: { creditNoteId: n.id } }, parseAs: 'blob' })), `${n.number}.pdf`)}
                    >
                      PDF
                    </Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Card>
      )}
    </>
  );
}

/** رقم سداد يعطيه الموظف لولي الأمر. الطلب المكرر يعيد الرقم نفسه ما دام صالحًا وبالمبلغ المتبقي. */
/** صفحة الدفع كما تصل ولي الأمر: يرسلها الموظف لمن فقد رسالته، ويجرّبها المدير في تجربته. */
function PayLink({ invoiceId }: { invoiceId: string }) {
  const { t } = useTranslation();
  const [url, setUrl] = useState<string>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const clipboard = useClipboard({ timeout: 2500 });
  const ask = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setUrl((await unwrap(staffApi.sis.GET('/fees/invoices/{invoiceId}/pay-link', { params: { path: { invoiceId } } }))).url);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <>
      <Group>
        <Button variant="light" size="compact-sm" loading={busy} onClick={ask}>
          {t('invoice.payLink')}
        </Button>
      </Group>
      <ErrorAlert error={error} />
      <Modal opened={!!url} onClose={() => setUrl(undefined)} title={t('invoice.payLink')} size="sm">
        {url && (
          <Stack>
            <Text fz="sm" c="dimmed" lh={1.7}>
              {t('invoice.payLinkHint')}
            </Text>
            <TextInput aria-label={t('invoice.payLink')} value={url} readOnly dir="ltr" />
            <Group>
              <Button component="a" href={url} target="_blank" rel="noopener">
                {t('invoice.payLinkOpen')}
              </Button>
              <Button variant="default" onClick={() => clipboard.copy(url)}>
                {t(clipboard.copied ? 'invoice.payLinkCopied' : 'invoice.payLinkCopy')}
              </Button>
            </Group>
          </Stack>
        )}
      </Modal>
    </>
  );
}

function Sadad({ invoiceId }: { invoiceId: string }) {
  const { t } = useTranslation();
  const [bill, setBill] = useState<SisModel<'SadadBill'>>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const ask = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setBill(await unwrap(staffApi.sis.POST('/fees/invoices/{invoiceId}/sadad', { params: { path: { invoiceId } } })));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <>
      <Group>
        <Button variant="light" size="compact-sm" loading={busy} onClick={ask}>
          {t('sadad.number')}
        </Button>
      </Group>
      <ErrorAlert error={error} />
      <Modal opened={!!bill} onClose={() => setBill(undefined)} title={t('sadad.number')} size="sm">
        {bill && (
          <Stack>
            <SadadNumber bill={bill} />
            <Text fz="sm" c="dimmed">
              {t('sadad.staffHint')}
            </Text>
          </Stack>
        )}
      </Modal>
    </>
  );
}

/** إشعار دائن بمبلغ على كل سطر، حتى ما بقي منه. وإعادة كل سطور طالب تتيح تحرير قسطه ليصدر من جديد. */
function IssueCreditNote({ invoice, onIssued }: { invoice: Invoice; onIssued: (n: CreditNote) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [requestId, setRequestId] = useState<string | null>(null);
  const [amounts, setAmounts] = useState<Record<string, number>>({});
  const [reason, setReason] = useState<string | null>(null);
  const [note, setNote] = useState('');
  const [release, setRelease] = useState(false);
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);

  const lines = invoice.lines.filter((l) => leftOf(l) > 0);
  const chosen = lines.filter((l) => (amounts[l.id] ?? 0) > 0);
  const net = round2(chosen.reduce((s, l) => s + amounts[l.id]!, 0));
  const tax = round2(chosen.reduce((s, l) => s + taxOf(l, amounts[l.id]!), 0));
  // من شمله الإشعار يُعاد كله: عندها يمكن تحرير قسطه
  const students = new Set(chosen.map((l) => l.student_id));
  const releasable = !invoice.is_opening_balance && !invoice.is_final && chosen.length > 0 && lines.filter((l) => students.has(l.student_id)).every((l) => amounts[l.id] === leftOf(l));
  const ready = chosen.length > 0 && !!reason && (reason !== 'other' || note.trim() !== '') && chosen.every((l) => amounts[l.id]! <= leftOf(l));

  const open = () => {
    setRequestId(crypto.randomUUID()); // طلب واحد لكل فتح: الضغط مرتين لا يصدر إشعارين
    setAmounts({});
    setReason(null);
    setNote('');
    setRelease(false);
    setError(undefined);
  };
  const issue = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const body = { request_id: requestId!, reason_code: reason!, note: note.trim() || null, release: release && releasable, lines: chosen.map((l) => ({ invoice_line_id: l.id, amount: amounts[l.id]! })) };
      onIssued(await unwrap(staffApi.sis.POST('/fees/invoices/{invoiceId}/credit-notes', { params: { path: { invoiceId: invoice.id } }, body })));
      setRequestId(null);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const nameOf = (id: string) => localized(invoice.students.find((s) => s.student_id === id)?.name, locale);

  return (
    <>
      <Button onClick={open}>{t('creditNote.issue')}</Button>
      <Modal opened={requestId !== null} onClose={() => setRequestId(null)} title={t('creditNote.title', { number: isolate(invoice.number) })} size="xl">
        <Stack>
          <Group justify="space-between">
            <Text c="dimmed" fz="sm">
              {t('creditNote.hint')}
            </Text>
            <Button variant="light" size="compact-sm" onClick={() => setAmounts(Object.fromEntries(lines.map((l) => [l.id, leftOf(l)])))}>
              {t('creditNote.all')}
            </Button>
          </Group>
          <Table.ScrollContainer minWidth={520}>
            <Table>
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>{t('money.item')}</Table.Th>
                  <Table.Th>{t('creditNote.left')}</Table.Th>
                  <Table.Th>{t('creditNote.amount')}</Table.Th>
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {lines.map((l) => (
                  <Table.Tr key={l.id}>
                    <Table.Td>
                      {localized(l.item, locale)}
                      <Text fz="xs" c="dimmed">
                        {nameOf(l.student_id)}
                      </Text>
                    </Table.Td>
                    <Table.Td>{money(leftOf(l))}</Table.Td>
                    <Table.Td>
                      <NumberInput
                        aria-label={`${t('creditNote.amount')} · ${localized(l.item, locale)} · ${nameOf(l.student_id)}`}
                        w={140}
                        min={0}
                        decimalScale={2}
                        thousandSeparator=","
                        hideControls
                        value={amounts[l.id] ?? ''}
                        error={(amounts[l.id] ?? 0) > leftOf(l)}
                        onChange={(v) => setAmounts({ ...amounts, [l.id]: v === '' ? 0 : Number(v) })}
                      />
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
          <Select label={t('creditNote.reason')} value={reason} onChange={setReason} data={['correction', 'discount_granted', 'other'].map((r) => ({ value: r, label: t(`creditNote.reason.${r}`) }))} />
          <Textarea label={t('creditNote.note')} description={t('creditNote.noteHint')} maxLength={300} value={note} onChange={(e) => setNote(e.currentTarget.value)} />
          {!invoice.is_opening_balance && !invoice.is_final && <Checkbox label={t('creditNote.release')} description={t('creditNote.releaseHint')} checked={release && releasable} disabled={!releasable} onChange={(e) => setRelease(e.currentTarget.checked)} />}
          <SimpleGrid cols={3} p="md" style={{ background: tokens.color.surfaceMuted, borderRadius: tokens.radius.md }}>
            {([['creditNote.net', net], ['money.tax', tax], ['creditNote.total', round2(net + tax)]] as const).map(([label, value]) => (
              <div key={label} role="group" aria-label={t(label)}>
                <Text fz="sm" c="dimmed">
                  {t(label)}
                </Text>
                <Text fw={700}>{money(-value || 0)}</Text>
              </div>
            ))}
          </SimpleGrid>
          <Text fz="sm" c="dimmed">
            {t('creditNote.effect', { before: money(invoice.outstanding), after: money(round2(invoice.outstanding - net - tax)) })}
          </Text>
          <ErrorAlert error={error} />
          <Group>
            <Button loading={busy} disabled={!ready} onClick={issue}>
              {t('creditNote.confirm')}
            </Button>
            <Button variant="default" onClick={() => setRequestId(null)}>
              {t('action.cancel')}
            </Button>
          </Group>
        </Stack>
      </Modal>
    </>
  );
}
