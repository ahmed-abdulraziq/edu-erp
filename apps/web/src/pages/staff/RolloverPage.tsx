import { Alert, Anchor, Badge, Button, Drawer, Group, Modal, Paper, SegmentedControl, SimpleGrid, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { CreateYear } from './CreateYear';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from './ui';

type Preview = SisModel<'RolloverPreview'>;
type Result = SisModel<'RolloverResult'>;
type Grade = SisModel<'RolloverGrade'>;
type Student = SisModel<'RolloverStudentItem'>;

/** ما يقترحه الخادم من النتيجة وحدها: اختياره يمسح القرار بدل أن يسجل قرارًا يطابقه. */
const suggested = (s: Student, last: boolean) => (s.reason === 'repeat' ? 'repeat' : s.reason == null || s.reason === 'passed' || (s.reason === 'promoted' && !last) ? 'promote' : null);

function useDecide(yearId: string, onPreview: (p: Preview) => void) {
  const [error, setError] = useState<unknown>();
  const decide = async (s: Student, last: boolean, choice: string) => {
    const action = choice === 'graduate' ? 'promote' : choice;
    setError(undefined);
    try {
      onPreview(
        await unwrap(
          staffApi.sis.PUT('/rollovers/{toYearId}/students', { params: { path: { toYearId: yearId } }, body: { items: [{ student_id: s.id, action: action === suggested(s, last) ? 'auto' : action }] } }),
        ),
      );
      return true;
    } catch (e) {
      setError(e);
      return false;
    }
  };
  return { error, decide };
}

function Choice({ student: s, last, onChoose, size = 'xs' }: { student: Student; last: boolean; onChoose: (v: string) => void; size?: string }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const stay = last ? 'graduate' : 'promote';
  return (
    <SegmentedControl
      size={size}
      aria-label={localized(s.legal_name, locale)}
      value={s.action}
      onChange={onChoose}
      color={s.action === stay ? 'teal' : s.action === 'repeat' ? 'orange.9' : 'gray'}
      data={[stay, 'repeat', 'leave'].map((a) => ({ value: a, label: t(`rollover.action.${a}`) }))}
    />
  );
}

/** من لم تحسمه نتيجته ينتظر المدرسة، ومعه من ينتقل بمواد أو يعيد ليُراجع. لا اعتماد وأحدهم بلا قرار. */
function NeedsReview({ yearId, preview, onPreview }: { yearId: string; preview: Preview; onPreview: (p: Preview) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const list = useLoad(() => unwrap(staffApi.sis.GET('/rollovers/{toYearId}/students', { params: { path: { toYearId: yearId }, query: { undecided: true } } })), [yearId, preview]);
  const { error, decide } = useDecide(yearId, onPreview);
  const last = preview.grades.at(-1)?.grade.id;
  if (!list.data?.length) return <ErrorAlert error={list.error} />;
  return (
    <Card>
      <CardTitle>{t('rollover.review.title')}</CardTitle>
      <ErrorAlert error={error} />
      <Table.ScrollContainer minWidth={640}>
        <Table verticalSpacing="sm" horizontalSpacing="lg" data-testid="undecided">
          <Table.Thead>
            <Table.Tr>
              <Table.Th>{t('docs.student')}</Table.Th>
              <Table.Th>{t('rollover.why')}</Table.Th>
              <Table.Th>{t('rollover.decision')}</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {list.data.map((s) => (
              <Table.Tr key={s.id}>
                <Table.Td>
                  <Text fw={600} component={Link} to={`/students/${s.id}?tab=results`} c="inherit">
                    {localized(s.legal_name, locale)}
                  </Text>
                  <Text fz="sm" c="dimmed">
                    {localized(s.grade.name, locale)}
                    {s.section_code && ` / ${isolate(s.section_code)}`}
                  </Text>
                </Table.Td>
                <Table.Td>
                  <Reason student={s} />
                </Table.Td>
                <Table.Td>
                  <Choice student={s} last={s.grade.id === last} size="sm" onChoose={(v) => void decide(s, s.grade.id === last, v)} />
                </Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </Table.ScrollContainer>
    </Card>
  );
}

function Reason({ student: s }: { student: Student }) {
  const { t } = useTranslation();
  return (
    <Group gap="xs">
      {s.reason && <Text fz="sm">{t(`rollover.reason.${s.reason}`, { count: String(s.failed_subjects) })}</Text>}
      {s.decided && (
        <Badge variant="light" tt="none" radius="sm" color="blue">
          {t('rollover.decided')}
        </Badge>
      )}
    </Group>
  );
}

function Stat({ label, value, tone }: { label: string; value: number; tone?: string }) {
  return (
    <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }} role="group" aria-label={label}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz={tokens.font.size.stat} fw={700} mt={6} c={tone}>
        {value}
      </Text>
    </Paper>
  );
}

/** طلاب صف: من يعيد ومن لن يعود. كل اختيار يُحفظ فورًا وتعود به الأعداد من الخادم. */
function GradeDrawer({ yearId, grade, onClose, onPreview }: { yearId: string; grade: Grade | null; onClose: () => void; onPreview: (p: Preview) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [search, setSearch] = useState('');
  const { error, decide } = useDecide(yearId, onPreview);
  const gradeId = grade?.grade.id;
  const students = useLoad(
    () => (gradeId ? unwrap(staffApi.sis.GET('/rollovers/{toYearId}/students', { params: { path: { toYearId: yearId }, query: { grade_id: gradeId } } })) : Promise.resolve([])),
    [yearId, gradeId],
  );
  const last = grade?.next_grade == null;
  const choose = async (s: Student, choice: string) => {
    if (await decide(s, last, choice)) students.reload(); // الشعبة المقترحة لغيره قد تتغير بخلوّ مكان
  };
  const q = search.trim();
  return (
    <Drawer opened={grade !== null} onClose={onClose} position="left" size="xl" title={grade ? localized(grade.grade.name, locale) : ''}>
      <LoadState loaded={students}>
        {(list) => (
          <Stack>
            <TextInput placeholder={t('rollover.search')} aria-label={t('rollover.search')} value={search} onChange={(e) => setSearch(e.currentTarget.value)} />
            <ErrorAlert error={error} />
            {list
              .filter((s) => !q || localized(s.legal_name, locale).includes(q) || (s.legal_name.en ?? '').toLowerCase().includes(q.toLowerCase()) || s.student_number.startsWith(q))
              .map((s) => (
                <Group key={s.id} justify="space-between" wrap="wrap" gap="xs" py={8} style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
                  <div>
                    <Text fw={500}>{localized(s.legal_name, locale)}</Text>
                    <Text fz="sm" c="dimmed">
                      <Ltr>{s.student_number}</Ltr> · {s.section_code ?? t('staff.students.unplaced')}
                      {s.next_grade && ` ${locale === 'ar' ? '←' : '→'} ${localized(s.next_grade.name, locale)} · ${s.next_section_code ?? t('staff.students.unplaced')}`}
                    </Text>
                    <Reason student={s} />
                  </div>
                  <Choice student={s} last={last} onChoose={(v) => void choose(s, v)} />
                </Group>
              ))}
          </Stack>
        )}
      </LoadState>
    </Drawer>
  );
}

function ReviewRollover({ yearId, onDone }: { yearId: string; onDone: (r: Result, year: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/rollovers/{toYearId}', { params: { path: { toYearId: yearId } } })), [yearId]);
  const [current, setCurrent] = useState<Preview>();
  const [grade, setGrade] = useState<Grade | null>(null);
  const [asking, { open, close }] = useDisclosure();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();

  const refresh = () => {
    setCurrent(undefined);
    loaded.reload();
  };
  const copy = async () => {
    setError(undefined);
    try {
      await unwrap(staffApi.sis.POST('/academic/years/{yearId}/copy-sections', { params: { path: { yearId } } }));
      refresh();
    } catch (e) {
      setError(e);
    }
  };
  const approve = async (p: Preview) => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(await unwrap(staffApi.sis.POST('/rollovers/{toYearId}/approve', { params: { path: { toYearId: yearId } }, body: { counts: p.counts } })), p.to_year.code);
    } catch (e) {
      setError(e);
      if (e instanceof ApiError && e.code === 'rollover_changed') refresh();
    } finally {
      setBusy(false);
      close();
    }
  };

  return (
    <LoadState loaded={loaded}>
      {(fetched) => {
        const p = current ?? fetched;
        const fromResults = p.grades.some((g) => g.from_results);
        const arrow = locale === 'ar' ? '←' : '→';
        return (
          <>
            <PageHeader
              title={t('rollover.title')}
              subtitle={t('rollover.subtitle', { from: isolate(p.from_year.code), to: isolate(p.to_year.code) })}
              actions={
                <Button size="md" onClick={open} disabled={p.blockers.length > 0 || p.counts.undecided > 0}>
                  {t('rollover.approve')}
                </Button>
              }
            />
            {p.blockers.length > 0 ? (
              <Alert color="yellow" variant="light">
                {t('rollover.blocked', { date: formatDate(p.approvable_from, locale) })}
              </Alert>
            ) : (
              <Text c="dimmed">{t(fromResults ? 'rollover.fromResults' : 'rollover.saved')}</Text>
            )}
            {p.counts.undecided > 0 && (
              <Alert color="yellow" variant="light" role="status" title={t('rollover.undecidedTitle', { count: String(p.counts.undecided) })}>
                {t('rollover.undecidedText')}
              </Alert>
            )}
            <ErrorAlert error={error} />
            {fromResults && <NeedsReview yearId={yearId} preview={p} onPreview={setCurrent} />}
            <SimpleGrid cols={{ base: 2, sm: fromResults ? 5 : 4 }}>
              <Stat label={t('rollover.promoted')} value={p.counts.promoted} />
              <Stat label={t('rollover.graduated')} value={p.counts.graduated} />
              <Stat label={t('rollover.repeated')} value={p.counts.repeated} tone={p.counts.repeated ? tokens.color.warning : undefined} />
              <Stat label={t('rollover.leaving')} value={p.counts.leaving} tone={p.counts.leaving ? tokens.color.danger : undefined} />
              {fromResults && <Stat label={t('rollover.undecided')} value={p.counts.undecided} tone={p.counts.undecided ? tokens.color.warning : undefined} />}
            </SimpleGrid>
            <SimpleGrid cols={{ base: 1, lg: 2 }} spacing="lg" style={{ alignItems: 'start' }}>
              <Card>
                <CardTitle>{t('rollover.grades')}</CardTitle>
                <Text px="lg" pt="md" fz="sm" c="dimmed">
                  {t('rollover.gradesHint')}
                </Text>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Tbody>
                    {p.grades.map((g) => (
                      <Table.Tr key={g.grade.id}>
                        <Table.Td>
                          <Text fw={600}>{localized(g.grade.name, locale)}</Text>
                          <Text fz="sm" c="dimmed">
                            {arrow} {g.next_grade ? localized(g.next_grade.name, locale) : t('rollover.graduates')}
                          </Text>
                        </Table.Td>
                        <Table.Td>{g.students}</Table.Td>
                        <Table.Td>
                          <Group gap={6}>
                            {g.undecided > 0 && (
                              <Badge variant="light" tt="none" color="orange">
                                {t('rollover.undecided')} {g.undecided}
                              </Badge>
                            )}
                            {g.repeated > 0 && (
                              <Badge variant="light" tt="none" color="yellow">
                                {t('rollover.action.repeat')} {g.repeated}
                              </Badge>
                            )}
                            {g.leaving > 0 && (
                              <Badge variant="light" tt="none" color="gray">
                                {t('rollover.action.leave')} {g.leaving}
                              </Badge>
                            )}
                          </Group>
                        </Table.Td>
                        <Table.Td style={{ textAlign: 'end' }}>
                          <Button size="xs" variant="light" onClick={() => setGrade(g)} aria-label={`${t('rollover.review')} · ${localized(g.grade.name, locale)}`}>
                            {t('rollover.review')}
                          </Button>
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Card>
              <Card>
                <CardTitle
                  actions={
                    <Button size="xs" variant="subtle" onClick={copy}>
                      {t('rollover.copySections')}
                    </Button>
                  }
                >
                  {t('rollover.nextSections')}
                </CardTitle>
                <Text px="lg" pt="md" fz="sm" c="dimmed">
                  {t('rollover.nextSectionsHint')}
                </Text>
                <Table verticalSpacing="sm" horizontalSpacing="lg">
                  <Table.Tbody>
                    {p.next_year.map((g) => (
                      <Table.Tr key={g.grade.id}>
                        <Table.Td>
                          <Text fw={600}>{localized(g.grade.name, locale)}</Text>
                          <Text fz="sm" c="dimmed">
                            {t('rollover.incoming', { count: String(g.incoming) })}
                          </Text>
                        </Table.Td>
                        <Table.Td>
                          <Group gap={6}>
                            {g.sections.map((s) => (
                              <Badge key={s.id} variant="light" radius="sm" tt="none" color={s.capacity != null && s.students >= s.capacity ? 'yellow' : 'teal'}>
                                <Ltr>
                                  {s.code} {s.students}
                                  {s.capacity != null && `/${s.capacity}`}
                                </Ltr>
                              </Badge>
                            ))}
                            {g.sections.length === 0 && (
                              <Text fz="sm" c="dimmed">
                                {t('rollover.noSections')}
                              </Text>
                            )}
                            {g.unplaced > 0 && (
                              <Badge variant="light" color="red" radius="sm" tt="none">
                                {t('rollover.unplaced', { count: String(g.unplaced) })}
                              </Badge>
                            )}
                          </Group>
                        </Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Card>
            </SimpleGrid>
            <GradeDrawer key={grade?.grade.id} yearId={yearId} grade={grade} onClose={() => setGrade(null)} onPreview={setCurrent} />
            <Modal opened={asking} onClose={close} title={t('rollover.approveTitle', { year: isolate(p.to_year.code) })}>
              <Stack>
                <Text>{t('rollover.approveText', { from: isolate(p.from_year.code), to: isolate(p.to_year.code) })}</Text>
                {(['promoted', 'graduated', 'repeated', 'leaving'] as const).map((k) => (
                  <Group key={k} justify="space-between">
                    <Text c="dimmed">{t(`rollover.${k}`)}</Text>
                    <Text fw={600}>{p.counts[k]}</Text>
                  </Group>
                ))}
                {p.unplaced > 0 && (
                  <Alert color="yellow" variant="light">
                    {t('rollover.unplaced', { count: String(p.unplaced) })}
                  </Alert>
                )}
                <Group>
                  <Button onClick={() => void approve(p)} loading={busy}>
                    {t('rollover.approve')}
                  </Button>
                  <Button variant="subtle" color="gray" onClick={close} disabled={busy}>
                    {t('action.cancel')}
                  </Button>
                </Group>
              </Stack>
            </Modal>
          </>
        );
      }}
    </LoadState>
  );
}

/** إعادة التسجيل السنوي: العام الجديد إن لم يوجد، ثم المراجعة، ثم الاعتماد. */
export function RolloverPage() {
  const { t } = useTranslation();
  const years = useLoad(() => unwrap(staffApi.sis.GET('/academic/years')), []);
  const [done, setDone] = useState<{ result: Result; year: string }>();
  return (
    <>
      <Anchor component={Link} to="/academic" fz="sm">
        {t('academic.title')}
      </Anchor>
      {done ? (
        <Card>
          <Stack p="xl" gap="sm">
            <Text component="h1" m={0} fz={tokens.font.size.h2} fw={700} c={tokens.color.success}>
              {t('rollover.doneTitle', { year: isolate(done.year) })}
            </Text>
            <Text c="dimmed">
              {t('rollover.doneText', {
                placed: String(done.result.placed), unplaced: String(done.result.unplaced),
                graduated: String(done.result.counts.graduated), leaving: String(done.result.counts.leaving),
              })}
            </Text>
            <Group mt="sm">
              <Button component={Link} to="/academic">
                {t('rollover.toStructure')}
              </Button>
              <Button component={Link} to="/students" variant="default">
                {t('import.toStudents')}
              </Button>
            </Group>
          </Stack>
        </Card>
      ) : (
        <LoadState loaded={years}>
          {(list) => {
            const open = list.find((y) => y.status === 'open');
            const next = open && list.filter((y) => y.status === 'planned' && y.starts_on > open.starts_on).sort((a, b) => a.starts_on.localeCompare(b.starts_on))[0];
            if (next) return <ReviewRollover yearId={next.id} onDone={(result, year) => setDone({ result, year })} />;
            return (
              <>
                <PageHeader title={t('rollover.title')} />
                {open ? <CreateYear after={open.code} hint={t('rollover.createYear')} onDone={years.reload} /> : <Text c="dimmed">{t('rollover.noOpenYear')}</Text>}
              </>
            );
          }}
        </LoadState>
      )}
    </>
  );
}
