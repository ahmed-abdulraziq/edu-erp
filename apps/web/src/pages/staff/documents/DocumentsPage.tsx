import { Alert, Button, Group, Pagination, Progress, Select, SimpleGrid, Stack, Table, Tabs, Text, TextInput } from '@mantine/core';
import { useDebouncedValue } from '@mantine/hooks';
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { openLink } from '../../../components/download';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { schoolToday } from '../attendance';
import { timeOf } from '../money';
import { useSectionName, useTermName } from '../results/shared';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from '../ui';
import { IssueModal, type IssueTarget } from './IssueModal';
import { canIssue, canManageDocuments, DocumentTable, IssuedNote, plainOrder, ReasonModal, type DocumentRow } from './shared';

type Request = SisModel<'DocumentRequestRow'>;
type Batch = SisModel<'BatchRow'>;
const pageSize = 25;

/** الوثائق: طلبات أولياء الأمور أولًا، ثم ما صدر، ثم الإصدار لشعبة أو صف. */
export function DocumentsPage() {
  const { t } = useTranslation();
  const me = useMe();
  const issuer = canIssue(me);
  const [params, setParams] = useSearchParams();
  const tab = params.get('tab') ?? 'requests';
  const requests = useLoad(() => unwrap(staffApi.sis.GET('/document-requests')), []);
  const [target, setTarget] = useState<IssueTarget | null>(null);
  const [issued, setIssued] = useState<DocumentRow>();
  const [version, setVersion] = useState(0);
  const done = (d: DocumentRow) => {
    setTarget(null);
    setIssued(d);
    setVersion((v) => v + 1);
    requests.reload();
  };
  const waiting = requests.data?.length ?? 0;
  return (
    <>
      <PageHeader
        title={t('docs.title')}
        subtitle={requests.data && t('docs.subtitle', { waiting: String(waiting) })}
        actions={
          <>
            {canManageDocuments(me) && (
              <Button variant="default" component={Link} to="/documents/settings">
                {t('docs.settings')}
              </Button>
            )}
            {issuer && <Button onClick={() => setTarget({})}>{t('docs.issue')}</Button>}
          </>
        }
      />
      {issued && <IssuedNote key={issued.id} document={issued} />}
      <Tabs value={tab} onChange={(v) => setParams(v ? { tab: v } : {}, { replace: true })} keepMounted={false}>
        <Tabs.List mb="lg">
          <Tabs.Tab value="requests">
            {t('docs.tab.requests')}
            {waiting > 0 && ` · ${waiting}`}
          </Tabs.Tab>
          <Tabs.Tab value="issued">{t('docs.tab.issued')}</Tabs.Tab>
          {issuer && <Tabs.Tab value="batch">{t('docs.tab.batch')}</Tabs.Tab>}
        </Tabs.List>
        <Tabs.Panel value="requests">
          <LoadState loaded={requests}>{(list) => <Requests list={list} issuer={issuer} onWrite={(r) => setTarget({ request: r, student: { id: r.student_id, name: r.student_name } })} onIssued={done} reload={requests.reload} />}</LoadState>
        </Tabs.Panel>
        <Tabs.Panel value="issued">
          <Issued key={version} />
        </Tabs.Panel>
        {issuer && (
          <Tabs.Panel value="batch">
            <Batches />
          </Tabs.Panel>
        )}
      </Tabs>
      <IssueModal target={target} onClose={() => setTarget(null)} onIssued={done} />
    </>
  );
}

function Requests({ list, issuer, onWrite, onIssued, reload }: { list: Request[]; issuer: boolean; onWrite: (r: Request) => void; onIssued: (d: DocumentRow) => void; reload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [declining, setDeclining] = useState<Request | null>(null);
  const [busy, setBusy] = useState<string>();
  const [error, setError] = useState<unknown>();
  // الإفادة يُكتب نصها أولًا، وما سواها يصدر بضغطة
  const issue = async (r: Request) => {
    if (r.kind === 'statement') {
      onWrite(r);
      return;
    }
    setBusy(r.id);
    setError(undefined);
    try {
      onIssued(await unwrap(staffApi.sis.POST('/documents', { body: { ...plainOrder, student_id: r.student_id, kind: r.kind, addressed_to: r.addressed_to, request_id: r.id } })));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(undefined);
    }
  };
  return (
    <Stack>
      <ErrorAlert error={error} />
      <Card>
        <CardTitle>{t('docs.requests')}</CardTitle>
        {list.length === 0 ? (
          <Text p="lg" c="dimmed">
            {t('docs.requestsNone')}
          </Text>
        ) : (
          <Table.ScrollContainer minWidth={680}>
            <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="document-requests">
              <Table.Thead>
                <Table.Tr>
                  <Table.Th>{t('docs.student')}</Table.Th>
                  <Table.Th>{t('docs.kind')}</Table.Th>
                  <Table.Th>{t('docs.addressedTo')}</Table.Th>
                  <Table.Th>{t('docs.requestedAt')}</Table.Th>
                  <Table.Th />
                </Table.Tr>
              </Table.Thead>
              <Table.Tbody>
                {list.map((r) => (
                  <Table.Tr key={r.id}>
                    <Table.Td>
                      <Text fw={600} component={Link} to={`/students/${r.student_id}?tab=documents`} c="inherit">
                        {localized(r.student_name, locale)}
                      </Text>
                      <Text fz="sm" c="dimmed">
                        <Ltr>{r.student_number}</Ltr>
                        {r.guardian && ` · ${localized(r.guardian, locale)}`}
                      </Text>
                    </Table.Td>
                    <Table.Td>
                      {t(`doc.kind.${r.kind}`)}
                      {r.note && (
                        <Text fz="sm" c="dimmed">
                          {r.note}
                        </Text>
                      )}
                    </Table.Td>
                    <Table.Td>{r.addressed_to ?? t('docs.anyone')}</Table.Td>
                    <Table.Td style={{ whiteSpace: 'nowrap' }}>
                      {formatDate(r.created_at, locale)} · {isolate(timeOf(r.created_at))}
                    </Table.Td>
                    <Table.Td>
                      {issuer && (
                        <Group gap="xs" justify="flex-end" wrap="nowrap">
                          <Button size="xs" loading={busy === r.id} disabled={busy !== undefined && busy !== r.id} onClick={() => void issue(r)}>
                            {t('docs.issueNow')}
                          </Button>
                          <Button size="xs" variant="default" onClick={() => setDeclining(r)}>
                            {t('docs.decline')}
                          </Button>
                        </Group>
                      )}
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        )}
      </Card>
      <ReasonModal
        opened={declining !== null}
        onClose={() => setDeclining(null)}
        title={t('docs.declineTitle')}
        text={t('docs.declineHint')}
        label={t('docs.declineReason')}
        action={t('docs.declineDo')}
        onSubmit={async (reason) => {
          await unwrap(staffApi.sis.POST('/document-requests/{requestId}/decline', { params: { path: { requestId: declining!.id } }, body: { reason } }));
          setDeclining(null);
          reload();
        }}
      />
    </Stack>
  );
}

function Issued() {
  const { t } = useTranslation();
  const [text, setText] = useState('');
  const [q] = useDebouncedValue(text.trim(), 300);
  const [page, setPage] = useState(1);
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/documents', { params: { query: { q: q || undefined, page, page_size: pageSize } } })), [q, page]);
  return (
    <Card>
      <CardTitle
        actions={
          <TextInput
            placeholder={t('docs.search')}
            aria-label={t('docs.search')}
            value={text}
            w={260}
            onChange={(e) => {
              setText(e.currentTarget.value);
              setPage(1);
            }}
          />
        }
      >
        {t('docs.latest')}
      </CardTitle>
      <LoadState loaded={loaded}>
        {(data) => (
          <>
            <DocumentTable rows={data.items} withStudent empty={t('docs.none')} onChanged={loaded.reload} />
            {data.total > pageSize && <Pagination p="md" total={Math.ceil(data.total / pageSize)} value={page} onChange={setPage} />}
          </>
        )}
      </LoadState>
    </Card>
  );
}

function Batches() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const termName = useTermName();
  const results = me.features.includes('sis.results');
  const structure = useLoad(() => unwrap(staffApi.sis.GET('/academic/structure', {})), []);
  const years = useLoad(() => unwrap(staffApi.sis.GET('/academic/years')), []);
  const batches = useLoad(() => unwrap(staffApi.sis.GET('/document-batches')), []);
  const [kind, setKind] = useState(results ? 'end' : 'enrollment');
  const [gradeId, setGrade] = useState<string | null>(null);
  const [sectionId, setSection] = useState<string | null>(null);
  const [termId, setTerm] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();

  // تتقدم أمامه وهي تصدر في الخلفية
  const running = batches.data?.some((b) => b.status === 'waiting') ?? false;
  const { reload } = batches;
  useEffect(() => {
    if (!running) return;
    const timer = setInterval(reload, 1500);
    return () => clearInterval(timer);
  }, [running, reload]);

  const grades = structure.data?.stages.flatMap((s) => s.grades) ?? [];
  const sections = grades.find((g) => g.id === gradeId)?.sections ?? [];
  const terms = years.data?.find((y) => y.status === 'open')?.terms ?? [];
  const notice = kind === 'mid' || kind === 'end';
  const today = schoolToday();
  const term = termId ?? (terms.filter((x) => x.starts_on <= today).at(-1) ?? terms[0])?.id;
  const start = async () => {
    setBusy(true);
    setError(undefined);
    try {
      await unwrap(
        staffApi.sis.POST('/document-batches', {
          body: { kind: notice ? 'result_notice' : kind, coursework: kind === 'mid', grade_id: gradeId!, section_id: sectionId, term_id: notice ? (term ?? null) : null },
        }),
      );
      reload();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const kinds = [...(results ? [{ value: 'end', label: `${t('doc.kind.result_notice')} · ${t('result.kind.end')}` }, { value: 'mid', label: `${t('doc.kind.result_notice')} · ${t('result.kind.mid')}` }] : []),
    ...['enrollment', 'conduct', ...(results ? ['transcript'] : [])].map((k) => ({ value: k, label: t(`doc.kind.${k}`) }))];
  return (
    <Stack gap="lg">
      <Card p="lg">
        <Stack>
          <div>
            <Text component="h2" m={0} fw={700} fz="lg">
              {t('batch.title')}
            </Text>
            <Text c="dimmed">{t('batch.hint')}</Text>
          </div>
          <SimpleGrid cols={{ base: 1, xs: 2, md: 4 }}>
            <Select label={t('docs.kind')} value={kind} onChange={(v) => v && setKind(v)} allowDeselect={false} data={kinds} />
            {notice && terms.length > 0 && <Select label={t('batch.term')} value={term ?? null} onChange={setTerm} allowDeselect={false} data={terms.map((x) => ({ value: x.id, label: termName(x.code) }))} />}
            <Select
              label={t('batch.grade')}
              value={gradeId}
              onChange={(v) => (setGrade(v), setSection(null))}
              allowDeselect={false}
              data={grades.map((g) => ({ value: g.id, label: localized(g.name, locale) }))}
            />
            <Select label={t('batch.section')} placeholder={t('batch.wholeGrade')} value={sectionId} onChange={setSection} clearable disabled={!gradeId} data={sections.map((s) => ({ value: s.id, label: isolate(s.code) }))} />
          </SimpleGrid>
          <ErrorAlert error={error ?? structure.error ?? years.error} />
          <Button onClick={() => void start()} loading={busy} disabled={!gradeId} style={{ alignSelf: 'flex-start' }}>
            {t('batch.start')}
          </Button>
        </Stack>
      </Card>
      <LoadState loaded={batches}>{(list) => <>{list.map((b) => <BatchCard key={b.id} batch={b} />)}</>}</LoadState>
    </Stack>
  );
}

function BatchCard({ batch: b }: { batch: Batch }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const sectionName = useSectionName();
  const [error, setError] = useState<unknown>();
  const title = [
    t(`doc.kind.${b.kind}`), b.coursework && t('result.kind.mid'), b.section_code ? sectionName(b.grade, b.section_code) : localized(b.grade, locale), b.term_code && termName(b.term_code),
  ].filter(Boolean).join(' · ');
  const settled = b.done + b.skipped;
  return (
    <Card p="lg" role="group" aria-label={title}>
      <Group justify="space-between" align="center">
        <div style={{ flex: '1 1 300px' }}>
          <Text fw={700}>{title}</Text>
          <Text fz="sm" c="dimmed">
            {formatDate(b.created_at, locale)} · {isolate(timeOf(b.created_at))}
          </Text>
        </div>
        <div style={{ flex: '1 1 220px' }} role="status">
          {b.status === 'waiting' && <Progress value={b.total ? (settled * 100) / b.total : 0} aria-label={title} mb={6} />}
          <Text fz="sm" c="dimmed">
            {b.status === 'waiting' ? t('batch.progress', { done: String(settled), total: String(b.total) }) : b.status === 'ready' ? t('batch.ready', { done: String(b.done) }) : t('batch.failed')}
            {b.skipped > 0 && ` · ${t('batch.skipped', { count: String(b.skipped) })}`}
          </Text>
        </div>
        <Button variant={b.can_download ? 'filled' : 'default'} disabled={!b.can_download} onClick={() => void openLink(unwrap(staffApi.sis.GET('/document-batches/{batchId}/link', { params: { path: { batchId: b.id } } }))).catch(setError)}>
          {t('batch.download')}
        </Button>
      </Group>
      <ErrorAlert error={error} />
      {b.status === 'ready' && b.done > 0 && !b.can_download && (
        <Text fz="sm" c="dimmed" mt="xs">
          {t('batch.expired')}
        </Text>
      )}
      {b.skipped_students.length > 0 && (
        <Alert color="yellow" variant="light" mt="sm">
          {b.skipped_students.map((s) => (
            <Text key={s.student_id} fz="sm">
              {localized(s.name, locale)} · {t(`batch.skip.${s.reason}`)}
            </Text>
          ))}
        </Alert>
      )}
    </Card>
  );
}
