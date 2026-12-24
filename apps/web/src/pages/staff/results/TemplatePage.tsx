import { ActionIcon, Alert, Badge, Button, Checkbox, Grid, Group, Modal, MultiSelect, NumberInput, Select, Stack, Table, Text, TextInput } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useMemo, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useSearchParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { Card, CardTitle, PageHeader } from '../ui';
import './results.css';
import { useTermName } from './shared';

type Overview = SisModel<'TemplateOverview'>;
type Template = SisModel<'GradeTemplate'>;
type Subject = SisModel<'TemplateSubject'>;
type Item = SisModel<'TemplateItem'>;
type Component = 'tasks' | 'tests' | 'final';

const maxField = { tasks: 'tasks_max', tests: 'tests_max', final: 'final_max' } as const;
const total = (s: Subject) => s.tasks_max + s.tests_max + s.final_max;

/** ما يمنع حفظ المادة، بنفس قواعد الخادم، ليظهر وهي تُعدَّل. */
function problem(s: Subject): 'total_100' | 'items_invalid' | 'two_tests' | null {
  const count = (c: string) => s.items.filter((i) => i.component === c).length;
  const named = s.items.every((i) => i.name.ar?.trim()) && s.items.some((i) => i.part === 'end');
  if (s.model === 'levels') return named ? null : 'items_invalid';
  if (total(s) !== 100 || (s.model === 'final') !== s.final_max > 0) return 'total_100';
  const covered = s.tasks_max > 0 === count('tasks') > 0 && s.tests_max > 0 === count('tests') > 0 && count('final') === (s.final_max > 0 ? 1 : 0);
  if (!named || !covered || s.items.some((i) => !i.max || (i.component === 'final' && i.part !== 'end'))) return 'items_invalid';
  return s.tests_max > 0 && count('tests') < 2 ? 'two_tests' : null;
}

/** قالب التقييم لصف في فصل: يأتي من دليل الوزارة، ويعدّله المدير قبل أول رصد. */
export function TemplatePage() {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const term = params.get('term');
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/assessment/template', { params: { query: { term_id: term ?? undefined } } })), [term]);
  const set = (key: string, value: string) => {
    const next = new URLSearchParams(params);
    next.set(key, value);
    setParams(next, { replace: true });
  };
  if (loaded.error instanceof ApiError && loaded.error.code === 'no_terms') {
    return (
      <>
        <PageHeader title={t('template.title')} />
        <Alert color="yellow">{t('results.noTerms')}</Alert>
      </>
    );
  }
  return <LoadState loaded={loaded}>{(data) => <Setup data={data} grade={params.get('grade')} set={set} reload={loaded.reload} />}</LoadState>;
}

function Setup({ data, grade: asked, set, reload }: { data: Overview; grade: string | null; set: (key: string, value: string) => void; reload: () => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const grade = data.grades.find((g) => g.grade_id === asked) ?? data.grades.find((g) => g.subjects > 0) ?? data.grades[0];
  const [applied, setApplied] = useState<number>();
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const [dirty, setDirty] = useState(false);
  const apply = async () => {
    setBusy(true);
    setError(undefined);
    try {
      setApplied((await unwrap(staffApi.sis.POST('/assessment/template/apply', {}))).grades);
      reload();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const go = (key: string, value: string | null) => {
    if (value && (!dirty || window.confirm(t('sheet.leave')))) {
      setDirty(false);
      set(key, value);
    }
  };
  const missing = data.grades.some((g) => g.subjects === 0);
  return (
    <>
      <PageHeader title={t('template.title')} subtitle={t('template.subtitle')} />
      <Group align="flex-end">
        <Select label={t('results.grade')} w={220} allowDeselect={false} value={grade?.grade_id ?? null} data={data.grades.map((g) => ({ value: g.grade_id, label: localized(g.name, locale) }))} onChange={(v) => go('grade', v)} />
        <Select label={t('results.term')} w={180} allowDeselect={false} value={data.term.id} data={data.terms.map((x) => ({ value: x.id, label: termName(x.code) }))} onChange={(v) => go('term', v)} />
      </Group>
      {missing && (
        <Card p="lg">
          <Stack align="flex-start" gap="sm">
            <Text>{t('template.applyText')}</Text>
            <ErrorAlert error={error} />
            <Button onClick={apply} loading={busy}>
              {t('template.apply')}
            </Button>
          </Stack>
        </Card>
      )}
      {applied !== undefined && (
        <Alert color="teal" variant="light" role="status">
          {t('template.applied', { grades: String(applied) })}
        </Alert>
      )}
      {grade && grade.subjects > 0 && <Loader key={`${data.term.id}${grade.grade_id}`} data={data} gradeId={grade.grade_id} onDirty={setDirty} />}
      {grade && grade.subjects === 0 && <Text c="dimmed">{t('template.missing')}</Text>}
    </>
  );
}

function Loader({ data, gradeId, onDirty }: { data: Overview; gradeId: string; onDirty: (v: boolean) => void }) {
  const path = { termId: data.term.id, gradeId };
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/assessment/template/{termId}/{gradeId}', { params: { path } })), [path.termId, gradeId]);
  return <LoadState loaded={loaded}>{(template) => <Editor fetched={template} overview={data} onDirty={onDirty} />}</LoadState>;
}

function Editor({ fetched, overview, onDirty }: { fetched: Template; overview: Overview; onDirty: (v: boolean) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [template, setTemplate] = useState(fetched);
  const [subjects, setSubjects] = useState(fetched.subjects);
  const [rules, setRules] = useState(fetched.rules);
  const [active, setActive] = useState(fetched.subjects[0]?.subject_id);
  const [saved, setSaved] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const [changed, setChanged] = useState(false);
  const locked = template.published;
  const secondary = rules.scale === 'secondary';
  const current = subjects.find((s) => s.subject_id === active);
  const problems = useMemo(() => new Map(subjects.map((s) => [s.subject_id, problem(s)])), [subjects]);
  const missing = rules.has_average ? subjects.filter((s) => s.model !== 'levels' && s.in_average && !s.weekly_periods).length : 0;

  const touch = () => {
    setSaved(false);
    setChanged(true);
    onDirty(true);
  };
  const edit = (id: string, change: Partial<Subject>) => {
    setSubjects((list) => list.map((s) => (s.subject_id === id ? { ...s, ...change } : s)));
    touch();
  };
  const rule = (change: Partial<Template['rules']>) => {
    setRules((r) => ({ ...r, ...change }));
    touch();
  };
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const { pass_mark, final_min_percent, attendance_periods, conduct_periods } = rules;
      const next = await unwrap(
        staffApi.sis.PUT('/assessment/template/{termId}/{gradeId}', {
          params: { path: { termId: template.term.id, gradeId: template.grade_id } },
          body: { pass_mark, final_min_percent, attendance_periods, conduct_periods, subjects: subjects.map(({ name: _, locked: __, ...s }) => s) },
        }),
      );
      setTemplate(next);
      setSubjects(next.subjects);
      setRules(next.rules);
      setSaved(true);
      setChanged(false);
      onDirty(false);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const number = (s: Subject, field: 'weekly_periods' | 'tasks_max' | 'tests_max' | 'final_max', label: string, max: number, disabled: boolean) => (
    <NumberInput
      className="grade-input"
      hideControls
      min={field === 'weekly_periods' ? 1 : 0}
      max={max}
      allowDecimal={false}
      allowNegative={false}
      disabled={disabled}
      aria-label={`${label} · ${localized(s.name, locale)}`}
      placeholder={field === 'weekly_periods' ? undefined : '0'}
      value={s[field] || ''}
      onChange={(v) => edit(s.subject_id, { [field]: Number(v) || (field === 'weekly_periods' ? null : 0) })}
    />
  );
  const changeModel = (s: Subject, model: string) => {
    // تبديل النوع يعيد توزيع الدليل: 40 و20 و40 للختامي، و40 و60 للتكويني
    const items = s.items.filter((i) => i.component !== 'final');
    if (model === 'final') edit(s.subject_id, { model, tasks_max: 40, tests_max: 20, final_max: 40, items: [...items, { part: 'end', component: 'final', name: { ar: 'الاختبار النهائي', en: 'Final exam' }, max: 40 }] });
    else edit(s.subject_id, { model, tasks_max: 40, tests_max: 60, final_max: 0, items });
  };

  return (
    <>
      <Group justify="space-between">
        <Badge size="lg" variant="light" radius="sm" color={locked ? 'gray' : subjects.some((s) => s.locked) ? 'yellow' : 'teal'} styles={{ label: { textTransform: 'none' } }}>
          {t(locked ? 'template.published' : subjects.some((s) => s.locked) ? 'template.partly' : 'template.open')}
        </Badge>
        <Group>
          <CopyTemplate template={template} overview={overview} disabled={changed} />
          {!locked && (
            <Button onClick={save} loading={busy} disabled={!changed || [...problems.values()].some(Boolean)}>
              {t('template.save')}
            </Button>
          )}
        </Group>
      </Group>
      <ErrorAlert error={error} />
      {saved && (
        <Text c={tokens.color.success} role="status">
          {t('action.saved')}
        </Text>
      )}
      {missing > 0 && (
        <Alert color="yellow" variant="light">
          {t('template.periodsMissing', { count: String(missing) })}
        </Alert>
      )}
      <Card>
        <CardTitle
          actions={
            rules.has_average && (
              <Text fz="sm" c="dimmed">
                {t('template.total100')}
              </Text>
            )
          }
        >
          {t('template.subjects')}
        </CardTitle>
        <Table.ScrollContainer minWidth={920}>
          <Table verticalSpacing={6} horizontalSpacing="sm" data-testid="template">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('template.subject')}</Table.Th>
                <Table.Th>{t('template.model')}</Table.Th>
                {rules.has_average && <Table.Th>{t('template.periods')}</Table.Th>}
                <Table.Th>{t('template.tasks')}</Table.Th>
                <Table.Th>{t('template.tests')}</Table.Th>
                <Table.Th>{t('template.final')}</Table.Th>
                <Table.Th>{t('template.total')}</Table.Th>
                {rules.has_average && <Table.Th>{t('template.inAverage')}</Table.Th>}
                {secondary && <Table.Th>{t('template.extended')}</Table.Th>}
                <Table.Th />
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {subjects.map((s) => {
                const name = localized(s.name, locale);
                const issue = problems.get(s.subject_id);
                const fixed = locked || s.locked;
                const marks = s.model !== 'levels';
                return (
                  <Table.Tr key={s.subject_id} bg={s.subject_id === active ? tokens.color.surfaceMuted : undefined}>
                    <Table.Td>
                      <Text fw={600}>{name}</Text>
                      {issue ? (
                        <Text fz="xs" c={tokens.color.danger} role="alert">
                          {t(`template.error.${issue}`)}
                        </Text>
                      ) : (
                        s.locked && (
                          <Text fz="xs" c="dimmed">
                            {t('template.locked')}
                          </Text>
                        )
                      )}
                    </Table.Td>
                    <Table.Td>
                      {fixed || !marks ? (
                        <Badge variant="light" radius="sm" color={s.model === 'final' ? 'blue' : 'gray'}>
                          {t(`template.model.${s.model}`)}
                        </Badge>
                      ) : (
                        <Select
                          w={132}
                          allowDeselect={false}
                          aria-label={`${t('template.model')} · ${name}`}
                          data={['final', 'formative'].map((m) => ({ value: m, label: t(`template.model.${m}`) }))}
                          value={s.model}
                          onChange={(v) => v && v !== s.model && changeModel(s, v)}
                        />
                      )}
                    </Table.Td>
                    {rules.has_average && <Table.Td>{marks && number(s, 'weekly_periods', t('template.periods'), 40, locked)}</Table.Td>}
                    <Table.Td>{marks && number(s, 'tasks_max', t('template.tasks'), 100, fixed)}</Table.Td>
                    <Table.Td>{marks && number(s, 'tests_max', t('template.tests'), 100, fixed)}</Table.Td>
                    <Table.Td>{marks && (s.model === 'final' ? number(s, 'final_max', t('template.final'), 100, fixed) : '—')}</Table.Td>
                    <Table.Td fw={700} c={marks && total(s) !== 100 ? tokens.color.danger : undefined}>
                      {marks ? total(s) : '—'}
                    </Table.Td>
                    {rules.has_average && (
                      <Table.Td>
                        <Checkbox aria-label={`${t('template.inAverage')} · ${name}`} checked={s.in_average} disabled={locked} onChange={(e) => edit(s.subject_id, { in_average: e.currentTarget.checked })} />
                      </Table.Td>
                    )}
                    {secondary && (
                      <Table.Td>
                        <Checkbox aria-label={`${t('template.extended')} · ${name}`} checked={s.is_extended} disabled={locked} onChange={(e) => edit(s.subject_id, { is_extended: e.currentTarget.checked })} />
                      </Table.Td>
                    )}
                    <Table.Td>
                      <Group gap={4} wrap="nowrap" justify="flex-end">
                        <Button size="xs" variant={s.subject_id === active ? 'light' : 'subtle'} onClick={() => setActive(s.subject_id)} aria-label={t('template.editItems', { name })}>
                          {t('template.columns')}
                        </Button>
                        {!fixed && (
                          <ActionIcon
                            variant="subtle"
                            color="red"
                            size={36}
                            aria-label={t('template.removeSubject', { name })}
                            onClick={() => {
                              setSubjects((list) => list.filter((x) => x !== s));
                              touch();
                            }}
                          >
                            ×
                          </ActionIcon>
                        )}
                      </Group>
                    </Table.Td>
                  </Table.Tr>
                );
              })}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
        {!locked && (
          <div style={{ padding: 16 }}>
            <AddSubject
              used={subjects.map((s) => s.subject_id)}
              onAdd={(id, name) => {
                setSubjects((list) => [...list, fresh(id, name)]);
                setActive(id);
                touch();
              }}
            />
          </div>
        )}
      </Card>
      <Grid gap="lg">
        <Grid.Col span={{ base: 12, lg: 8 }}>
          {current && <Items key={current.subject_id} subject={current} disabled={locked || current.locked} onChange={(items) => edit(current.subject_id, { items })} />}
        </Grid.Col>
        <Grid.Col span={{ base: 12, lg: 4 }}>
          <Rules rules={rules} disabled={locked || template.rules_locked} onChange={rule} />
        </Grid.Col>
      </Grid>
    </>
  );
}

/** مادة تضيفها المدرسة: تكوينية خارج المعدل، كما في القواعد لما هو خارج خطة الوزارة. */
const fresh = (subject_id: string, name: Subject['name']): Subject => {
  const item = (part: string, component: string, ar: string, en: string, max: number): Item => ({ part, component, name: { ar, en }, max });
  return {
    subject_id, name, model: 'formative', tasks_max: 40, tests_max: 60, final_max: 0, weekly_periods: null, in_average: false, is_extended: false, locked: false,
    items: [
      item('mid', 'tasks', 'مهام ومشاركة 1', 'Tasks 1', 20), item('mid', 'tests', 'تقويم 1', 'Assessment 1', 30),
      item('end', 'tasks', 'مهام ومشاركة 2', 'Tasks 2', 20), item('end', 'tests', 'تقويم 2', 'Assessment 2', 30),
    ],
  };
};

function AddSubject({ used, onAdd }: { used: string[]; onAdd: (id: string, name: Subject['name']) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/academic/subjects')), []);
  const free = (loaded.data ?? []).filter((s) => !used.includes(s.id));
  if (free.length === 0) return null;
  return (
    <Select
      w={260}
      searchable
      placeholder={t('template.addSubject')}
      aria-label={t('template.addSubject')}
      value={null}
      data={free.map((s) => ({ value: s.id, label: localized(s.name, locale) }))}
      onChange={(v) => {
        const s = free.find((x) => x.id === v);
        if (s) onAdd(s.id, s.name);
      }}
    />
  );
}

function Items({ subject, disabled, onChange }: { subject: Subject; disabled: boolean; onChange: (items: Item[]) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const marks = subject.model !== 'levels';
  const set = (i: number, change: Partial<Item>) => onChange(subject.items.map((x, n) => (n === i ? { ...x, ...change } : x)));
  const components: Component[] = subject.model === 'final' ? ['tasks', 'tests', 'final'] : ['tasks', 'tests'];
  return (
    <Card role="region" aria-label={t('template.items', { name: localized(subject.name, locale) })}>
      <CardTitle>{t('template.items', { name: localized(subject.name, locale) })}</CardTitle>
      <Stack p="lg" gap="sm">
        {marks && (
          <Text fz="sm" c="dimmed">
            {t('template.itemsText')}
          </Text>
        )}
        {subject.items.map((item, i) => (
          <Group key={i} gap={6} wrap="wrap" align="flex-end" style={{ borderBottom: `1px solid ${tokens.color.divider}`, paddingBottom: 10 }}>
            <TextInput label={t('template.item')} size="sm" style={{ flex: '1 1 130px' }} maxLength={60} disabled={disabled} value={item.name.ar ?? ''} onChange={(e) => set(i, { name: { ...item.name, ar: e.currentTarget.value } })} />
            <TextInput label={t('template.itemEn')} size="sm" dir="ltr" style={{ flex: '1 1 110px' }} maxLength={60} disabled={disabled} value={item.name.en ?? ''} onChange={(e) => set(i, { name: { ...item.name, en: e.currentTarget.value || null } })} />
            {marks && (
              <>
                <Select
                  label={t('template.component')}
                  size="sm"
                  w={136}
                  allowDeselect={false}
                  disabled={disabled}
                  value={item.component}
                  data={components.map((c) => ({ value: c, label: t(`template.${c}`) }))}
                  onChange={(v) => v && set(i, v === 'final' ? { component: v, part: 'end', max: subject[maxField.final] } : { component: v })}
                />
                <NumberInput label={t('template.max')} size="sm" w={70} hideControls min={1} max={100} decimalScale={2} allowNegative={false} disabled={disabled} value={item.max ?? ''} onChange={(v) => set(i, { max: Number(v) || null })} />
              </>
            )}
            <Select
              label={t('template.when')}
              size="sm"
              w={164}
              allowDeselect={false}
              disabled={disabled || item.component === 'final'}
              value={item.part}
              data={['mid', 'end'].map((p) => ({ value: p, label: t(`template.part.${p}`) }))}
              onChange={(v) => v && set(i, { part: v })}
            />
            {!disabled && subject.items.length > 1 && (
              <ActionIcon variant="subtle" color="red" size={36} aria-label={t('template.removeSubject', { name: localized(item.name, locale) })} onClick={() => onChange(subject.items.filter((_, n) => n !== i))}>
                ×
              </ActionIcon>
            )}
          </Group>
        ))}
        {!disabled && (
          <Button variant="default" size="sm" style={{ alignSelf: 'flex-start' }} onClick={() => onChange([...subject.items, { part: 'end', component: marks ? 'tasks' : 'level', name: { ar: '', en: null }, max: marks ? 10 : null }])}>
            {t('template.addItem')}
          </Button>
        )}
        {marks && (
          <Text fz="sm" c="dimmed">
            {t('template.average')}
          </Text>
        )}
      </Stack>
    </Card>
  );
}

function Rules({ rules, disabled, onChange }: { rules: Template['rules']; disabled: boolean; onChange: (change: Partial<Template['rules']>) => void }) {
  const { t } = useTranslation();
  const row = (label: string, control: ReactNode) => (
    <Group justify="space-between" wrap="nowrap" style={{ borderBottom: `1px solid ${tokens.color.divider}`, paddingBottom: 10 }}>
      <Text>{label}</Text>
      {control}
    </Group>
  );
  const field = (name: 'pass_mark' | 'final_min_percent' | 'attendance_periods' | 'conduct_periods', label: string, min: number, max: number) =>
    row(
      label,
      <NumberInput className="grade-input" hideControls min={min} max={max} allowDecimal={false} allowNegative={false} clampBehavior="strict" disabled={disabled} aria-label={label} value={rules[name]} onChange={(v) => v !== '' && onChange({ [name]: Number(v) })} />,
    );
  return (
    <Card role="region" aria-label={t('template.rules')}>
      <CardTitle>{t('template.rules')}</CardTitle>
      <Stack p="lg" gap="sm">
        {row(t('template.basis'), <Text fw={600}>{t(`template.basis.${rules.basis}`)}</Text>)}
        {field('pass_mark', t('template.passMark'), 1, 100)}
        {field('final_min_percent', t('template.finalMin'), 0, 100)}
        {rules.has_average && field('attendance_periods', t('template.attendancePeriods'), 0, 40)}
        {rules.has_average && field('conduct_periods', t('template.conductPeriods'), 0, 40)}
      </Stack>
    </Card>
  );
}

function CopyTemplate({ template, overview, disabled }: { template: Template; overview: Overview; disabled: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const termName = useTermName();
  const [opened, { open, close }] = useDisclosure();
  const [grades, setGrades] = useState<string[]>([template.grade_id]);
  const [terms, setTerms] = useState<string[]>([]);
  const [done, setDone] = useState<number>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const copy = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const path = { termId: template.term.id, gradeId: template.grade_id };
      setDone((await unwrap(staffApi.sis.POST('/assessment/template/{termId}/{gradeId}/copy', { params: { path }, body: { grade_ids: grades, term_ids: terms } }))).grades);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <>
      <Button variant="default" onClick={() => (setDone(undefined), open())} disabled={disabled}>
        {t('template.copy')}
      </Button>
      <Modal opened={opened} onClose={close} title={t('template.copy')} centered closeButtonProps={{ 'aria-label': t('action.close') }}>
        <Stack>
          <Text fz="sm" c="dimmed">
            {t('template.copyText')}
          </Text>
          <MultiSelect label={t('results.grade')} data={overview.grades.map((g) => ({ value: g.grade_id, label: localized(g.name, locale) }))} value={grades} onChange={setGrades} />
          <MultiSelect label={t('results.term')} data={overview.terms.map((x) => ({ value: x.id, label: termName(x.code) }))} value={terms} onChange={setTerms} />
          <ErrorAlert error={error} />
          {done !== undefined && (
            <Alert color="teal" variant="light" role="status">
              {t('template.copied', { grades: String(done) })}
            </Alert>
          )}
          <Button onClick={copy} loading={busy} disabled={grades.length === 0 || terms.length === 0}>
            {t('template.copy')}
          </Button>
        </Stack>
      </Modal>
    </>
  );
}
