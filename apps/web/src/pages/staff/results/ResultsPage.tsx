import { Alert, Badge, Button, Group, Modal, SegmentedControl, Select, SimpleGrid, Stack, Table, Text, UnstyledButton } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, CardTitle, formatDate, isolate, PageHeader } from '../ui';
import { loadSheet, ReviewPanel } from './ReviewPanel';
import './results.css';
import { canManage, canPublish, canSeeAll, SheetBadge, useSectionName, useTermName, type Kind } from './shared';

type Overview = SisModel<'ResultsOverview'>;
type Section = SisModel<'OverviewSection'>;
type Subject = SisModel<'OverviewSubject'>;

const release = (s: Section, kind: Kind) => s.releases.find((r) => r.kind === kind);
const stateOf = (s: Subject, kind: Kind) => (kind === 'mid' ? s.mid : s.end);
const needed = (s: Section, kind: Kind) => s.subjects.filter((x) => stateOf(x, kind));
const approved = (s: Section, kind: Kind) => needed(s, kind).filter((x) => stateOf(x, kind)!.status === 'approved' && (kind === 'mid' || !x.mid || x.mid.status === 'approved')).length;

function isReady(s: Section, kind: Kind) {
  if (release(s, kind) || s.students === 0) return false;
  if (kind === 'second') return s.retakes > 0 && s.retakes === s.retakes_approved;
  if (kind === 'carry') return s.carries > 0 && s.carries === s.carries_approved;
  return needed(s, kind).length > 0 && approved(s, kind) === needed(s, kind).length;
}

/** النتائج: مواد المعلم ليرصدها، أو شعب المدرسة وموادها لمن يراجع وينشر. */
export function ResultsPage() {
  const { t } = useTranslation();
  const me = useMe();
  const [params, setParams] = useSearchParams();
  const term = params.get('term');
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/assessment/overview', { params: { query: { term_id: term ?? undefined } } })), [term]);
  const set = (values: Record<string, string>) => {
    const next = new URLSearchParams(params);
    for (const [k, v] of Object.entries(values)) next.set(k, v);
    setParams(next, { replace: true });
  };
  if (loaded.error instanceof ApiError && loaded.error.code === 'no_terms') {
    return (
      <>
        <PageHeader title={t('nav.results')} />
        <Alert color="yellow">{t('results.noTerms')}</Alert>
      </>
    );
  }
  return <LoadState loaded={loaded}>{(data) => (canSeeAll(me) ? <SchoolResults data={data} set={set} params={params} reload={loaded.reload} /> : <TeacherResults data={data} set={set} />)}</LoadState>;
}

function TermSelect({ data, set }: { data: Overview; set: (v: Record<string, string>) => void }) {
  const { t } = useTranslation();
  const name = useTermName();
  if (data.terms.length < 2) return null;
  return (
    <Select
      aria-label={t('results.term')}
      w={160}
      allowDeselect={false}
      value={data.term.id}
      data={data.terms.map((x) => ({ value: x.id, label: name(x.code) }))}
      onChange={(v) => v && set({ term: v })}
    />
  );
}

/** مواد المعلم في شعبه: الذي أُعيد إليه أولًا، ثم ما لم يكتمل. للجوال قبل غيره. */
function TeacherResults({ data, set }: { data: Overview; set: (v: Record<string, string>) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const sectionName = useSectionName();
  const rank = (s: Subject) => ([s.mid?.status, s.end.status].includes('returned') ? 0 : s.end.status === 'approved' ? 2 : 1);
  const rows = data.sections.flatMap((section) => section.subjects.filter((x) => x.mine).map((subject) => ({ section, subject }))).sort((a, b) => rank(a.subject) - rank(b.subject));
  const retakes = data.sections.some((s) => s.retakes + s.carries > 0);
  return (
    <>
      <PageHeader title={t('results.mineTitle', { term: termName(data.term.code) })} actions={<TermSelect data={data} set={set} />} />
      {retakes && (
        <Group>
          <Button variant="default" component={Link} to={`/results/retakes?term=${data.term.id}`}>
            {t('results.retakes')}
          </Button>
        </Group>
      )}
      {rows.length === 0 && (
        <Card p="lg">
          <Text c="dimmed">{t('results.mineNone')}</Text>
        </Card>
      )}
      <SimpleGrid cols={{ base: 1, sm: 2 }} spacing="md">
        {rows.map(({ section, subject }) => {
          const title = `${localized(subject.subject, locale)} · ${sectionName(section.grade, section.code)}`;
          return (
            <Card key={`${section.section_id}${subject.plan_id}`} p="md" role="group" aria-label={title}>
              <Stack gap="sm">
                <Text fw={700} fz={tokens.font.size.h3}>
                  {title}
                </Text>
                {(['mid', 'end'] as const).map((kind) => {
                  const state = stateOf(subject, kind);
                  if (!state) return null;
                  const editable = !['submitted', 'approved'].includes(state.status);
                  return (
                    <Group key={kind} justify="space-between" wrap="nowrap">
                      <div>
                        <Group gap="xs">
                          <Text fw={500}>{t(`result.kind.${kind}`)}</Text>
                          <SheetBadge status={state.status} />
                        </Group>
                        {editable && (
                          <Text fz="sm" c="dimmed">
                            {t('results.entered', { n: String(state.entered), total: String(state.expected) })}
                          </Text>
                        )}
                      </div>
                      <Button component={Link} to={`/results/sheets/${section.section_id}/${subject.plan_id}/${kind}`} variant={editable && state.status !== 'none' ? 'filled' : 'default'}>
                        {t(editable ? 'results.enter' : 'results.view')}
                      </Button>
                    </Group>
                  );
                })}
              </Stack>
            </Card>
          );
        })}
      </SimpleGrid>
    </>
  );
}

function SchoolResults({ data, params, set, reload }: { data: Overview; params: URLSearchParams; set: (v: Record<string, string>) => void; reload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const termName = useTermName();
  const [selected, setSelected] = useState<{ section: string; plan: string } | null>(null);
  const [done, setDone] = useState<string>();

  const resits = data.sections.some((s) => s.retakes > 0);
  const carries = data.sections.some((s) => s.carries > 0);
  const kinds: Kind[] = ['mid', 'end', ...(resits ? (['second'] as const) : []), ...(carries ? (['carry'] as const) : [])];
  // بلا اختيار: الجزء الذي فيه كشوف تنتظر، وإلا نهاية الفصل إن نُشرت أعماله
  const waiting = (s: Section, kind: Kind) => (kind === 'mid' || kind === 'end' ? s.subjects.filter((x) => stateOf(x, kind)?.status === 'submitted').length : 0);
  const asked = params.get('kind') as Kind | null;
  const kind = asked && kinds.includes(asked) ? asked : data.sections.some((s) => waiting(s, 'mid') > 0) || !data.sections.some((s) => release(s, 'mid')) ? 'mid' : 'end';

  const grades = [...new Map(data.sections.map((s) => [s.grade_id, s.grade])).entries()].map(([id, name]) => {
    const sections = data.sections.filter((s) => s.grade_id === id);
    return { id, name, sections, waiting: sections.reduce((n, s) => n + waiting(s, kind), 0) };
  });
  const grade = grades.find((g) => g.id === params.get('grade')) ?? grades.find((g) => g.waiting > 0) ?? grades.find((g) => g.sections.some((s) => s.subjects.length > 0)) ?? grades[0];
  const pending = data.sections.reduce((n, s) => n + waiting(s, 'mid') + waiting(s, 'end'), 0);

  return (
    <>
      <PageHeader
        title={t('results.title', { term: termName(data.term.code) })}
        subtitle={t('results.subtitle', { sections: String(data.sections.length), pending: String(pending) })}
        actions={
          <>
            <TermSelect data={data} set={set} />
            {(resits || carries) && (
              <Button variant="default" component={Link} to={`/results/retakes?term=${data.term.id}`}>
                {t('results.retakes')}
              </Button>
            )}
            {canManage(me) && (
              <Button variant="default" component={Link} to={`/results/template?term=${data.term.id}`}>
                {t('template.title')}
              </Button>
            )}
          </>
        }
      />
      <Group gap="sm" role="group" aria-label={t('results.grade')}>
        {grades.map((g) => (
          <Button key={g.id} size="sm" variant={g.id === grade?.id ? 'light' : 'default'} aria-pressed={g.id === grade?.id} onClick={() => (setSelected(null), set({ grade: g.id }))}
            rightSection={g.waiting > 0 ? <Badge size="sm" circle={g.waiting < 10} color="blue" aria-label={t('results.pendingIn', { count: String(g.waiting) })}>{g.waiting}</Badge> : undefined}>
            {localized(g.name, locale)}
          </Button>
        ))}
      </Group>
      <SegmentedControl style={{ alignSelf: 'flex-start' }} value={kind} aria-label={t('results.kind')} onChange={(v) => (setSelected(null), set({ kind: v }))} data={kinds.map((k) => ({ value: k, label: t(`result.kind.${k}`) }))} />
      {done && (
        <Alert color="teal" variant="light" role="status" withCloseButton closeButtonLabel={t('action.close')} onClose={() => setDone(undefined)}>
          {done}
        </Alert>
      )}
      {grade && (
        <Card>
          <CardTitle actions={canPublish(me) && <PublishReady key={`${grade.id}${kind}`} term={data.term.id} kind={kind} sections={grade.sections.filter((s) => isReady(s, kind))} onDone={(text) => (setDone(text), reload())} />}>
            {localized(grade.name, locale)}
          </CardTitle>
          {grade.sections.every((s) => s.subjects.length === 0) ? (
            <Stack p="lg" align="flex-start">
              <Text c="dimmed">{t('results.noTemplate')}</Text>
              {canManage(me) && (
                <Button component={Link} to={`/results/template?term=${data.term.id}&grade=${grade.id}`}>
                  {t('results.openTemplate')}
                </Button>
              )}
            </Stack>
          ) : (
            <SectionsTable sections={grade.sections} kind={kind} term={data.term.id} selected={selected} onSelect={setSelected} />
          )}
        </Card>
      )}
      {selected && (kind === 'mid' || kind === 'end') && (
        <Selected
          key={`${selected.section}${selected.plan}${kind}`}
          {...selected}
          part={kind}
          onDecided={(text) => {
            setDone(text);
            setSelected(null);
            reload();
          }}
        />
      )}
      <Text fz="sm" c="dimmed">
        {t('results.note')}
      </Text>
    </>
  );
}

function Selected({ section, plan, part, onDecided }: { section: string; plan: string; part: 'mid' | 'end'; onDecided: (text: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => loadSheet(section, plan, part), [section, plan, part]);
  return (
    <LoadState loaded={loaded}>
      {(sheet) => <ReviewPanel sheet={sheet} showOpen onDecided={(next, ok) => onDecided(t(ok ? 'review.approved' : 'review.returned', { subject: localized(next.subject, locale) }))} />}
    </LoadState>
  );
}

function SectionsTable({ sections, kind, term, selected, onSelect }: { sections: Section[]; kind: Kind; term: string; selected: { section: string; plan: string } | null; onSelect: (s: { section: string; plan: string }) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const sheets = kind === 'mid' || kind === 'end';
  const subjects = sheets ? sections[0]!.subjects.filter((x) => stateOf(x, kind)) : [];
  return (
    <Table.ScrollContainer minWidth={320 + subjects.length * 110}>
      <Table verticalSpacing={6} horizontalSpacing="md">
        <Table.Thead>
          <Table.Tr>
            <Table.Th>{t('results.section')}</Table.Th>
            <Table.Th ta="center">{t('results.approvedCount')}</Table.Th>
            <Table.Th>{t('results.publishCol')}</Table.Th>
            {subjects.map((s) => (
              <Table.Th key={s.plan_id} ta="center">
                {localized(s.subject, locale)}
              </Table.Th>
            ))}
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>
          {sections.map((s) => {
            const [n, total] = kind === 'second' ? [s.retakes_approved, s.retakes] : kind === 'carry' ? [s.carries_approved, s.carries] : [approved(s, kind), needed(s, kind).length];
            const out = release(s, kind);
            return (
              <Table.Tr key={s.section_id}>
                <Table.Td fw={600}>
                  {isolate(s.code)}
                  {kind === 'end' && s.conduct_missing > 0 && (
                    <Text component={Link} to={`/results/conduct/${s.section_id}/${term}`} fz="xs" c="dimmed" display="block" td="underline">
                      {t('results.conduct')}
                    </Text>
                  )}
                </Table.Td>
                {/* قبل المواد: يبقى ظاهرًا حين تطول قائمتها */}
                <Table.Td ta="center">{total > 0 ? t('results.countOf', { n: String(n), total: String(total) }) : '—'}</Table.Td>
                <Table.Td>
                  {out ? (
                    <Text component={Link} to={`/results/sections/${s.section_id}/${term}/${kind}`} fz="sm" td="underline" c="brand">
                      {t('results.publishedOn', { date: formatDate(out.published_at, locale) })}
                    </Text>
                  ) : isReady(s, kind) ? (
                    <Button size="xs" component={Link} to={`/results/sections/${s.section_id}/${term}/${kind}`}>
                      {t('results.preview')}
                    </Button>
                  ) : (
                    <Text fz="sm" c="dimmed">
                      {total > 0 ? t('results.waiting') : '—'}
                    </Text>
                  )}
                </Table.Td>
                {subjects.map((c) => {
                  const x = s.subjects.find((y) => y.plan_id === c.plan_id);
                  const state = x && stateOf(x, kind);
                  const on = selected?.section === s.section_id && selected.plan === c.plan_id;
                  return (
                    <Table.Td key={c.plan_id} ta="center">
                      {state && (
                        <UnstyledButton
                          className="status-chip"
                          aria-pressed={on}
                          aria-label={`${s.code} · ${localized(c.subject, locale)}: ${t(`results.status.${state.status}`)}`}
                          onClick={() => onSelect({ section: s.section_id, plan: c.plan_id })}
                        >
                          <SheetBadge status={state.status} />
                          {!x.teacher && state.status === 'none' && (
                            <Text fz={11} c="dimmed">
                              {t('results.noTeacher')}
                            </Text>
                          )}
                        </UnstyledButton>
                      )}
                    </Table.Td>
                  );
                })}
              </Table.Tr>
            );
          })}
        </Table.Tbody>
      </Table>
    </Table.ScrollContainer>
  );
}

/** نشر كل ما اكتمل من شعب الصف بضغطة: كل شعبة معاملتها وحدها، وما تعذّر منها يُذكر باسمه. */
function PublishReady({ sections, term, kind, onDone }: { sections: Section[]; term: string; kind: Kind; onDone: (text: string) => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  if (sections.length < 2 && !opened) return null;
  const run = async () => {
    setBusy(true);
    setError(undefined);
    const failed: string[] = [];
    try {
      for (const s of sections) {
        try {
          await unwrap(staffApi.sis.POST('/assessment/sections/{sectionId}/terms/{termId}/publish', { params: { path: { sectionId: s.section_id, termId: term } }, body: { kind } }));
        } catch (e) {
          if (!(e instanceof ApiError) || e.status !== 409) throw e;
          failed.push(isolate(s.code));
        }
      }
      close();
      const count = String(sections.length - failed.length);
      onDone(failed.length > 0 ? t('results.publishReadySome', { count, rest: String(failed.length), names: failed.join('، ') }) : t('results.publishReadyDone', { count }));
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const count = String(sections.length);
  return (
    <>
      <Button size="sm" onClick={open}>
        {t('results.publishReady', { count })}
      </Button>
      <Modal opened={opened} onClose={close} title={t('results.publishReady', { count })} centered closeButtonProps={{ 'aria-label': t('action.close') }}>
        <Stack>
          <Text>{t('results.publishReadyText', { count })}</Text>
          <ErrorAlert error={error} />
          <Group>
            <Button onClick={run} loading={busy}>
              {t('publish.publish')}
            </Button>
            <Button variant="default" onClick={close} disabled={busy}>
              {t('action.cancel')}
            </Button>
          </Group>
        </Stack>
      </Modal>
    </>
  );
}
