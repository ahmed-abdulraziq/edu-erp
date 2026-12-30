import { Alert, Anchor, Badge, Button, Group, Modal, Pagination, SegmentedControl, Select, SimpleGrid, Skeleton, Stack, Table, Tabs, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { FeeYear } from './FeeYear';
import { money, timeOf } from './money';
import { can, useMe, wholeSchool } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from './ui';

type Overview = SisModel<'IssueOverview'>;
type Batch = SisModel<'IssueBatch'>;
type Preview = SisModel<'IssuePreview'>;
type Result = SisModel<'IssueResult'>;
type CreditNote = SisModel<'CreditNoteItem'>;
const pageSize = 25;

/** الفواتير والإشعارات الدائنة: إصدار القسط بعد معاينته، والإصدارات السابقة، وكل الفواتير. */
export function InvoicesPage() {
  const { t } = useTranslation();
  const me = useMe();
  const issuer = can(me, 'sis.fees', 'sis.fees.issue');
  // الإصدار للمدرسة كلها، فمن قُصر على فرع يرى فواتير فرعه وحدها
  const whole = !me.viewed && wholeSchool(me, 'sis.fees.read');
  const [tab, setTab] = useState<string | null>(whole ? 'issue' : 'invoices');
  return (
    <FeeYear>
      {(yearId, picker) => (
        <YearInvoices key={yearId} yearId={yearId} whole={whole}>
          {(overview, notes, reload) => (
            <>
              <PageHeader title={t('invoices.title')} subtitle={overview && <NextIssue overview={overview} />} actions={
                  <>
                    {picker}
                    {issuer && (
                      <Button component={Link} to="/students/import/balances" variant="default">
                        {t('invoices.opening')}
                      </Button>
                    )}
                  </>
                }
              />
              <Tabs value={tab} onChange={setTab} keepMounted={false}>
                <Tabs.List mb="lg">
                  {overview && <Tabs.Tab value="issue">{t('invoices.tab.issue')}</Tabs.Tab>}
                  <Tabs.Tab value="invoices">{t('invoices.tab.invoices')}</Tabs.Tab>
                  <Tabs.Tab value="notes">{t('invoices.tab.notes')}</Tabs.Tab>
                </Tabs.List>
                {overview && <Tabs.Panel value="issue">
                  <Stack gap="lg">
                    <Issue overview={overview} onIssued={reload} />
                    <SimpleGrid cols={{ base: 1, md: 2 }} style={{ alignItems: 'start' }}>
                      <Runs overview={overview} />
                      <Card>
                        <CardTitle
                          actions={
                            notes.length > 5 && (
                              <Button variant="subtle" size="compact-sm" onClick={() => setTab('notes')}>
                                {t('invoices.all')}
                              </Button>
                            )
                          }
                        >
                          {t('invoices.latestNotes')}
                        </CardTitle>
                        <CreditNotes notes={notes.slice(0, 5)} />
                      </Card>
                    </SimpleGrid>
                  </Stack>
                </Tabs.Panel>}
                <Tabs.Panel value="invoices">
                  <InvoiceList yearId={yearId} />
                </Tabs.Panel>
                <Tabs.Panel value="notes">
                  <Card>
                    <CreditNotes notes={notes} />
                  </Card>
                </Tabs.Panel>
              </Tabs>
            </>
          )}
        </YearInvoices>
      )}
    </FeeYear>
  );
}

function YearInvoices({ yearId, whole, children }: { yearId: string; whole: boolean; children: (overview: Overview | null, notes: CreditNote[], reload: () => void) => ReactNode }) {
  const loaded = useLoad(
    () =>
      Promise.all([
        whole ? unwrap(staffApi.sis.GET('/fees/years/{yearId}/issuing', { params: { path: { yearId } } })) : null,
        unwrap(staffApi.sis.GET('/fees/credit-notes', { params: { query: { year_id: yearId } } })),
      ]),
    [yearId, whole],
  );
  return <LoadState loaded={loaded}>{([overview, notes]) => children(overview, notes, loaded.reload)}</LoadState>;
}

function NextIssue({ overview }: { overview: Overview }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const next = overview.batches.find((b) => b.due_on === overview.next_due_on);
  if (!next) return <>{t('invoices.nextNone')}</>;
  const values = { n: String(next.installment_seq), date: formatDate(next.issue_on, locale) };
  return <>{t(overview.auto_issue ? 'invoices.nextAuto' : 'invoices.nextManual', values)}</>;
}

function Figure({ label, value, note }: { label: string; value: ReactNode; note?: ReactNode }) {
  return (
    <div role="group" aria-label={label}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz={tokens.font.size.h2} fw={700}>
        {value}
      </Text>
      {note && (
        <Text fz="xs" c="dimmed">
          {note}
        </Text>
      )}
    </div>
  );
}

function Check({ ok, warning, children }: { ok: boolean; warning?: boolean; children: ReactNode }) {
  const { t } = useTranslation();
  const color = ok ? tokens.color.success : warning ? tokens.color.warning : tokens.color.danger;
  return (
    <Group gap="sm" wrap="nowrap" align="flex-start" component="li">
      <Text span fw={700} c={color} role="img" aria-label={t(ok ? 'invoices.check.ok' : warning ? 'invoices.check.warning' : 'invoices.check.blocked')}>
        {ok ? '✓' : '!'}
      </Text>
      <Text fz="sm">{children}</Text>
    </Group>
  );
}

/** المعاينة هي ما سيصدر بالضبط: يُرسل عددها وإجماليها مع الطلب، فإن تغيّر شيء بعدها لا يصدر شيء. */
function Issue({ overview, onIssued }: { overview: Overview; onIssued: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const [due, setDue] = useState(overview.next_due_on ?? overview.batches.at(-1)?.due_on ?? null);
  const [result, setResult] = useState<Result>();
  const [error, setError] = useState<unknown>();
  const [confirming, setConfirming] = useState(false);
  const [busy, setBusy] = useState(false);
  const yearId = overview.year_id;
  const preview = useLoad(() => (due ? unwrap(staffApi.sis.GET('/fees/years/{yearId}/issuing/preview', { params: { path: { yearId }, query: { due_on: due } } })) : Promise.resolve(null)), [yearId, due]);
  const batch = overview.batches.find((b) => b.due_on === due);
  if (!batch) {
    return (
      <Card p="lg">
        <Text c="dimmed">{t('invoices.noBatches')}</Text>
      </Card>
    );
  }

  const issue = async (p: Preview) => {
    setBusy(true);
    setError(undefined);
    try {
      setResult(await unwrap(staffApi.sis.POST('/fees/years/{yearId}/issuing', { params: { path: { yearId } }, body: { due_on: p.due_on, invoices: p.invoices, total: p.total } })));
      onIssued();
    } catch (e) {
      setError(e);
    } finally {
      preview.reload();
      setConfirming(false);
      setBusy(false);
    }
  };
  const label = (b: Batch) => `${t('invoices.installment', { n: String(b.installment_seq) })} · ${formatDate(b.due_on, locale)}`;

  return (
    <Card>
      <CardTitle
        actions={
          <Select
            aria-label={t('invoices.pickInstallment')}
            w={280}
            allowDeselect={false}
            data={overview.batches.map((b) => ({ value: b.due_on, label: label(b) }))}
            value={due}
            onChange={(v) => {
              setDue(v);
              setResult(undefined);
              setError(undefined);
            }}
          />
        }
      >
        {t('invoices.preview.title', { n: String(batch.installment_seq) })}
      </CardTitle>
      <Stack p="lg" gap="lg">
        <Text c="dimmed" fz="sm">
          {t('invoices.preview.due', { date: formatDate(batch.due_on, locale), plans: batch.plans.map((p) => localized(p, locale)).join(t('list.separator')) })}
        </Text>
        {result && (
          <Alert color="teal" variant="light" role="status">
            {t('invoices.issued', { count: money(result.invoices), total: money(result.total), from: isolate(result.first_number ?? ''), to: isolate(result.last_number ?? '') })}
          </Alert>
        )}
        <ErrorAlert error={error} />
        {preview.loading ? (
          <Skeleton h={220} aria-label="loading" />
        ) : (
          <LoadState loaded={preview}>
            {(p) =>
              p && (
                <>
                  <SimpleGrid cols={{ base: 2, sm: 5 }}>
                    <Figure label={t('invoices.figure.invoices')} value={money(p.invoices)} note={t('invoices.figure.students', { count: money(p.students) })} />
                    <Figure label={t('money.subtotal')} value={money(p.subtotal)} />
                    <Figure label={t('money.discounts')} value={money(-p.discount || 0)} />
                    <Figure label={t('money.tax')} value={money(p.tax)} />
                    <Figure label={t('invoices.figure.total')} value={t('money.sar', { amount: money(p.total) })} />
                  </SimpleGrid>
                  <SimpleGrid cols={{ base: 1, md: 2 }} spacing="xl">
                    {p.samples.length > 0 && <Samples preview={p} />}
                    <Stack>
                      <Text fw={700}>{t('invoices.checks')}</Text>
                      <Stack component="ul" gap="xs" m={0} p={0}>
                        <Check ok={p.fees_approved}>{t(p.fees_approved ? 'invoices.check.approved' : 'invoices.check.notApproved')}</Check>
                        <Check ok={!p.e_invoice_problem}>
                          {p.e_invoice_problem ? t(`einvoice.problem.${p.e_invoice_problem}`) : t('invoices.check.einvoice')}{' '}
                          {(p.e_invoice_problem || !p.fees_approved) && (
                            <Anchor component={Link} to="/fees" fz="sm">
                              {t('nav.fees')}
                            </Anchor>
                          )}
                        </Check>
                        <Check ok>{p.already_billed === 0 ? t('invoices.check.noneBilled') : t('invoices.check.billed', { count: money(p.already_billed) })}</Check>
                        <Check ok={p.blocked_count === 0} warning>
                          {p.blocked_count === 0 ? t('invoices.check.allPayers') : t('invoices.check.skipped', { count: money(p.blocked_count) })} {p.blocked_count > 0 && <Blocked preview={p} />}
                        </Check>
                      </Stack>
                      {can(me, 'sis.fees', 'sis.fees.issue') && (
                        <>
                          <Button size="md" disabled={p.invoices === 0 || !p.fees_approved || !!p.e_invoice_problem} onClick={() => setConfirming(true)}>
                            {t('invoices.issueNow', { count: money(p.invoices) })}
                          </Button>
                          <Text fz="sm" c="dimmed">
                            {t('invoices.immutable')}
                          </Text>
                        </>
                      )}
                    </Stack>
                  </SimpleGrid>
                  <Modal opened={confirming} onClose={() => setConfirming(false)} title={t('invoices.confirm.title')}>
                    <Stack>
                      <Text>{t('invoices.confirm.body', { count: money(p.invoices), total: money(p.total), date: formatDate(p.due_on, locale) })}</Text>
                      <Text c="dimmed" fz="sm">
                        {t('invoices.immutable')}
                      </Text>
                      <Group>
                        <Button loading={busy} onClick={() => issue(p)}>
                          {t('invoices.confirm.yes')}
                        </Button>
                        <Button variant="default" onClick={() => setConfirming(false)}>
                          {t('action.cancel')}
                        </Button>
                      </Group>
                    </Stack>
                  </Modal>
                </>
              )
            }
          </LoadState>
        )}
      </Stack>
    </Card>
  );
}

function Samples({ preview }: { preview: Preview }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <div>
      <Text fw={700} mb="xs">
        {t('invoices.samples', { shown: String(preview.samples.length), count: money(preview.invoices) })}
      </Text>
      <Table.ScrollContainer minWidth={420}>
        <Table verticalSpacing="xs">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('invoices.guardian')}</Table.Th>
              <Table.Th>{t('money.net')}</Table.Th>
              <Table.Th>{t('money.tax')}</Table.Th>
              <Table.Th>{t('money.total')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {preview.samples.map((s) => (
              <Table.Tr key={s.guardian_id}>
                <Table.Td>
                  <Text fw={600} fz="sm">
                    {localized(s.guardian, locale)}
                  </Text>
                  <Text fz="xs" c="dimmed">
                    {s.students.map((x) => localized(x.name, locale)).join(t('list.separator'))}
                  </Text>
                </Table.Td>
                <Table.Td>{money(s.total - s.tax)}</Table.Td>
                <Table.Td>{money(s.tax)}</Table.Td>
                <Table.Td fw={700}>{money(s.total)}</Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
    </div>
  );
}

function Blocked({ preview }: { preview: Preview }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [opened, setOpened] = useState(false);
  return (
    <>
      <Anchor component="button" type="button" fz="sm" onClick={() => setOpened(true)}>
        {t('invoices.showThem')}
      </Anchor>
      <Modal opened={opened} onClose={() => setOpened(false)} title={t('invoices.blocked.title')} size="lg">
        <Table>
          <Table.Tbody>
            {preview.blocked.map((b) => (
              <Table.Tr key={b.student_id}>
                <Table.Td>
                  <Anchor component={Link} to={`/students/${b.student_id}`}>
                    {localized(b.name, locale)}
                  </Anchor>
                </Table.Td>
                <Table.Td>{localized(b.grade_name, locale)}</Table.Td>
                <Table.Td>{t(`invoices.blocked.${b.reason}`)}</Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
        {preview.blocked_count > preview.blocked.length && (
          <Text fz="sm" c="dimmed" mt="sm">
            {t('invoices.blocked.more', { shown: String(preview.blocked.length), count: money(preview.blocked_count) })}
          </Text>
        )}
      </Modal>
    </>
  );
}

function Runs({ overview }: { overview: Overview }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  return (
    <Card>
      <CardTitle>{t('invoices.runs')}</CardTitle>
      {overview.runs.length === 0 ? (
        <Text c="dimmed" p="lg">
          {t('invoices.runs.empty')}
        </Text>
      ) : (
        <Table.ScrollContainer minWidth={420}>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('invoices.run')}</Table.Th>
                <Table.Th>{t('invoices.run.count')}</Table.Th>
                <Table.Th>{t('money.currency')}</Table.Th>
                <Table.Th>{t('invoices.run.reported')}</Table.Th>
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {overview.runs.map((r) => (
                <Table.Tr key={r.id}>
                  <Table.Td>
                    <Text fw={600} fz="sm">
                      {r.kind === 'opening_balance' ? t('invoices.opening') : r.kind === 'final' ? t('invoices.final') : t('invoices.installment', { n: String(r.installment_seq) })}
                    </Text>
                    <Text fz="xs" c="dimmed">
                      {formatDate(r.issued_at, locale)}، {isolate(timeOf(r.issued_at))} · {t(`invoices.trigger.${r.trigger}`)}
                    </Text>
                  </Table.Td>
                  <Table.Td>{money(r.invoice_count)}</Table.Td>
                  <Table.Td>{money(r.total)}</Table.Td>
                  <Table.Td>
                    {r.kind === 'opening_balance' ? t('invoices.notReported') : <Ltr>{`${r.reported} / ${r.invoice_count}`}</Ltr>}
                    {r.rejected > 0 && (
                      <Badge color="red" variant="light" ms="xs">
                        {t('invoices.rejectedCount', { count: String(r.rejected) })}
                      </Badge>
                    )}
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      )}
    </Card>
  );
}

function CreditNotes({ notes }: { notes: CreditNote[] }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  if (notes.length === 0) {
    return (
      <Text c="dimmed" p="lg">
        {t('invoices.notes.empty')}
      </Text>
    );
  }
  return (
    <Table verticalSpacing="sm" horizontalSpacing="lg">
      <Table.Tbody>
        {notes.map((n) => (
          <Table.Tr key={n.id}>
            <Table.Td>
              <Anchor component={Link} to={`/invoices/${n.invoice_id}`} fw={600} fz="sm">
                <Ltr>{n.number}</Ltr>
              </Anchor>
              <Text fz="xs" c="dimmed">
                {localized(n.guardian, locale)} · {t(`creditNote.reason.${n.reason_code}`)}
              </Text>
            </Table.Td>
            <Table.Td>
              <Text fz="xs" c="dimmed">
                {formatDate(n.issued_at, locale)}
              </Text>
            </Table.Td>
            <Table.Td fw={600}>{money(-n.total)}</Table.Td>
          </Table.Tr>
        ))}
      </Table.Tbody>
    </Table>
  );
}

const reportColor: Record<string, string> = { reported: 'teal', pending: 'gray', rejected: 'red' };

/** حال الإبلاغ لمنصة فاتورة. الرصيد الافتتاحي لا يُبلَّغ. */
export function ReportBadge({ status }: { status?: string | null }) {
  const { t } = useTranslation();
  return (
    <Badge variant="light" radius="sm" color={reportColor[status ?? ''] ?? 'gray'}>
      {t(status ? `reporting.${status}` : 'invoices.notReported')}
    </Badge>
  );
}

function InvoiceList({ yearId }: { yearId: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [q, setQ] = useState('');
  const [search] = useDebouncedValue(q.trim(), 300);
  const [filter, setFilter] = useState('');
  const [page, setPage] = useState(1);
  const loaded = useLoad(
    () => unwrap(staffApi.sis.GET('/fees/invoices', { params: { query: { year_id: yearId, q: search || undefined, filter: filter || undefined, page, page_size: pageSize } } })),
    [yearId, search, filter, page],
  );
  return (
    <Stack>
      <Group>
        <TextInput
          aria-label={t('invoices.search')}
          placeholder={t('invoices.search')}
          style={{ flex: 1, minWidth: 240 }}
          value={q}
          onChange={(e) => {
            setQ(e.currentTarget.value);
            setPage(1);
          }}
        />
        <SegmentedControl
          value={filter}
          onChange={(v) => {
            setFilter(v);
            setPage(1);
          }}
          data={['', 'outstanding', 'overdue', 'rejected'].map((v) => ({ value: v, label: t(`invoices.filter.${v || 'all'}`) }))}
        />
      </Group>
      <LoadState loaded={loaded}>
        {(data) => (
          <>
            <Text fz="sm" c="dimmed">
              {t('invoices.listTotals', { count: money(data.total), amount: money(data.total_amount), outstanding: money(data.outstanding) })}
            </Text>
            <Card>
              <Table.ScrollContainer minWidth={820}>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Thead>
                    <Table.Tr>
                      <Table.Th>{t('invoices.number')}</Table.Th>
                      <Table.Th>{t('invoices.guardian')}</Table.Th>
                      <Table.Th>{t('invoices.dueOn')}</Table.Th>
                      <Table.Th>{t('money.total')}</Table.Th>
                      <Table.Th>{t('money.outstanding')}</Table.Th>
                      <Table.Th>{t('invoices.run.reported')}</Table.Th>
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {data.items.map((i) => (
                      <Table.Tr key={i.id}>
                        <Table.Td>
                          <Anchor component={Link} to={`/invoices/${i.id}`} fw={600}>
                            <Ltr>{i.number}</Ltr>
                          </Anchor>
                          <Text fz="xs" c="dimmed">
                            {i.is_opening_balance ? t('invoices.openingOne') : i.is_final ? t('invoices.final') : t('invoices.installment', { n: String(i.installment_seq) })}
                          </Text>
                        </Table.Td>
                        <Table.Td>
                          <Text fz="sm">{localized(i.guardian, locale)}</Text>
                          <Text fz="xs" c="dimmed">
                            {i.students.map((s) => localized(s, locale)).join(t('list.separator'))}
                          </Text>
                        </Table.Td>
                        <Table.Td>{formatDate(i.due_on, locale)}</Table.Td>
                        <Table.Td>{money(i.total)}</Table.Td>
                        <Table.Td fw={600}>{money(i.outstanding)}</Table.Td>
                        <Table.Td>
                          <ReportBadge status={i.reporting_status} />
                        </Table.Td>
                      </Table.Tr>
                    ))}
                    {data.items.length === 0 && (
                      <Table.Tr>
                        <Table.Td colSpan={6}>
                          <Text c="dimmed" ta="center">
                            {t('invoices.empty')}
                          </Text>
                        </Table.Td>
                      </Table.Tr>
                    )}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            </Card>
            {data.total > pageSize && <Pagination value={page} onChange={setPage} total={Math.ceil(data.total / pageSize)} />}
          </>
        )}
      </LoadState>
    </Stack>
  );
}
