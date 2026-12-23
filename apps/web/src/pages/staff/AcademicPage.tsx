import { Alert, Badge, Button, Drawer, Group, NumberInput, Paper, Select, SimpleGrid, Stack, Table, Text, TextInput, UnstyledButton } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, Ltr, PageHeader } from './ui';

type Structure = SisModel<'AcademicStructure'>;
type GradeNode = SisModel<'GradeNode'>;

/** العام الدراسي الأول: رمزه وتاريخاه وفصلاه. */
function CreateYear({ onDone }: { onDone: () => void }) {
  const { t } = useTranslation();
  const year = new Date().getFullYear();
  const [v, setV] = useState({
    code: `${year}-${year + 1}`, startsOn: `${year}-08-23`, endsOn: `${year + 1}-06-10`,
    t1End: `${year + 1}-01-07`, t2Start: `${year + 1}-01-17`,
  });
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const created = await unwrap(
        staffApi.sis.POST('/academic/years', {
          body: {
            code: v.code.trim(), starts_on: v.startsOn, ends_on: v.endsOn,
            terms: [
              { code: 'T1', starts_on: v.startsOn, ends_on: v.t1End },
              { code: 'T2', starts_on: v.t2Start, ends_on: v.endsOn },
            ],
          },
        }),
      );
      await unwrap(staffApi.sis.POST('/academic/years/{yearId}/status', { params: { path: { yearId: created.id } }, body: { status: 'open' } }));
      onDone();
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const field = (key: keyof typeof v, label: string, type = 'date') => (
    <TextInput label={label} type={type} dir="ltr" value={v[key]} onChange={(e) => setV({ ...v, [key]: e.currentTarget.value })} />
  );
  return (
    <Card>
      <CardTitle>{t('academic.createYear')}</CardTitle>
      <Stack p="lg">
        <Text c="dimmed">{t('academic.noYear')}</Text>
        <SimpleGrid cols={{ base: 1, sm: 3 }}>
          {field('code', t('academic.yearCode'), 'text')}
          {field('startsOn', t('academic.startsOn'))}
          {field('endsOn', t('academic.endsOn'))}
          {field('t1End', `${t('academic.term', { n: '1' })} · ${t('academic.endsOn')}`)}
          {field('t2Start', `${t('academic.term', { n: '2' })} · ${t('academic.startsOn')}`)}
        </SimpleGrid>
        <ErrorAlert error={error} />
        <Group>
          <Button onClick={save} loading={busy}>
            {t('academic.createYear')}
          </Button>
        </Group>
      </Stack>
    </Card>
  );
}

function AddSection({ grade, yearId, onDone }: { grade: GradeNode; yearId: string; onDone: () => void }) {
  const { t } = useTranslation();
  const [opened, { open, close }] = useDisclosure();
  const [code, setCode] = useState('');
  const [capacity, setCapacity] = useState<number | string>(28);
  const [gender, setGender] = useState<string | null>('mixed');
  const [error, setError] = useState<unknown>();
  const save = async () => {
    try {
      await unwrap(
        staffApi.sis.POST('/academic/sections', {
          body: { academic_year_id: yearId, grade_id: grade.id, code: code.trim(), capacity: Number(capacity) || null, gender, campus_unit_id: null },
        }),
      );
      setCode('');
      close();
      onDone();
    } catch (e) {
      setError(e);
    }
  };
  if (!opened) {
    return (
      <Button variant="subtle" size="xs" onClick={open} aria-label={`${t('academic.addSection')} · ${grade.code}`}>
        + {t('academic.addSection')}
      </Button>
    );
  }
  return (
    <Group gap="xs" align="flex-end" wrap="wrap">
      <TextInput label={t('academic.sectionCode')} value={code} onChange={(e) => setCode(e.currentTarget.value)} w={110} size="xs" dir="ltr" autoFocus />
      <NumberInput label={t('academic.capacity')} value={capacity} onChange={setCapacity} min={1} max={60} w={90} size="xs" />
      <Select
        label={t('academic.gender')}
        size="xs"
        w={110}
        data={['boys', 'girls', 'mixed'].map((g) => ({ value: g, label: t(`sectionGender.${g}`) }))}
        value={gender}
        onChange={setGender}
        allowDeselect={false}
      />
      <Button size="xs" onClick={save} disabled={!code.trim()}>
        {t('action.add')}
      </Button>
      <Button size="xs" variant="subtle" color="gray" onClick={close}>
        {t('action.cancel')}
      </Button>
      {error !== undefined && (
        <div style={{ flexBasis: '100%' }}>
          <ErrorAlert error={error} />
        </div>
      )}
    </Group>
  );
}

/** بطاقة الشعبة: رائد الفصل ومعلمو المواد (يُحفظون معًا)، وطلابها. */
function SectionDrawer({ sectionId, onClose, onSaved, editable }: { sectionId: string | null; onClose: () => void; onSaved: () => void; editable: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const detail = useLoad(() => (sectionId ? unwrap(staffApi.sis.GET('/academic/sections/{sectionId}', { params: { path: { sectionId } } })) : Promise.resolve(undefined)), [sectionId]);
  const subjects = useLoad(() => unwrap(staffApi.sis.GET('/academic/subjects')), []);
  const teachers = useLoad(() => unwrap(staffApi.sis.GET('/academic/teachers')), []);
  const [draft, setDraft] = useState<Record<string, string | null>>({});
  const [loadedFor, setLoadedFor] = useState<string>();
  const [error, setError] = useState<unknown>();
  const [saved, setSaved] = useState(false);

  if (detail.data && loadedFor !== detail.data.id) {
    const next: Record<string, string | null> = {};
    for (const a of detail.data.assignments) next[a.is_homeroom ? 'homeroom' : a.subject!.id] = a.teacher.profile_id;
    setDraft(next);
    setLoadedFor(detail.data.id);
    setSaved(false);
    setError(undefined);
  }

  const teacherOptions = (teachers.data ?? []).map((p) => ({ value: p.profile_id, label: localized(p.name, locale) }));
  const save = async () => {
    setError(undefined);
    try {
      const assignments = Object.entries(draft)
        .filter(([, teacher]) => teacher)
        .map(([key, teacher]) => ({ subject_id: key === 'homeroom' ? null : key, teacher_profile_id: teacher!, is_homeroom: key === 'homeroom' }));
      await unwrap(staffApi.sis.PUT('/academic/sections/{sectionId}/assignments', { params: { path: { sectionId: sectionId! } }, body: { assignments } }));
      setSaved(true);
      onSaved();
    } catch (e) {
      setError(e);
    }
  };

  return (
    <Drawer opened={sectionId !== null} onClose={onClose} position="left" size="lg" title={detail.data ? `${localized(detail.data.grade.name, locale)} · ${detail.data.code}` : ''}>
      <LoadState loaded={detail}>
        {(d) =>
          d && (
            <Stack gap="lg">
              <Text c="dimmed" fz="sm">
                {t(`sectionGender.${d.gender ?? 'mixed'}`)} · {t('academic.enrolled', { enrolled: String(d.students.length), capacity: String(d.capacity ?? '∞') })}
              </Text>
              <Stack gap="sm">
                <Text fw={700}>{t('academic.assignments')}</Text>
                {teacherOptions.length === 0 && (
                  <Alert variant="light" color="yellow">
                    {t('academic.noTeachers')}{' '}
                    <Text component={Link} to="/staff" c="brand" span>
                      {t('nav.staff')}
                    </Text>
                  </Alert>
                )}
                <Select
                  label={t('academic.homeroom')}
                  data={teacherOptions}
                  value={draft.homeroom ?? null}
                  onChange={(v) => setDraft({ ...draft, homeroom: v })}
                  clearable
                  disabled={!editable}
                />
                <SimpleGrid cols={2} spacing="sm">
                  {(subjects.data ?? []).map((s) => (
                    <Select
                      key={s.id}
                      label={localized(s.name, locale)}
                      data={teacherOptions}
                      value={draft[s.id] ?? null}
                      onChange={(v) => setDraft({ ...draft, [s.id]: v })}
                      clearable
                      size="sm"
                      disabled={!editable}
                    />
                  ))}
                </SimpleGrid>
                <ErrorAlert error={error} />
                {saved && (
                  <Alert variant="light" color="teal">
                    {t('action.saved')}
                  </Alert>
                )}
                {editable && (
                  <Group>
                    <Button onClick={save}>{t('action.save')}</Button>
                  </Group>
                )}
              </Stack>
              <Stack gap={4}>
                <Text fw={700}>
                  {t('academic.students')} ({d.students.length})
                </Text>
                {d.students.map((s) => (
                  <Group key={s.id} justify="space-between" py={6} style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
                    <Text component={Link} to={`/students/${s.id}`} c="inherit">
                      {localized(s.legal_name, locale)}
                    </Text>
                    <Text c="dimmed" fz="sm">
                      <Ltr>{s.student_number}</Ltr>
                    </Text>
                  </Group>
                ))}
              </Stack>
            </Stack>
          )
        }
      </LoadState>
    </Drawer>
  );
}

function Stat({ label, value, tone }: { label: string; value: number; tone?: string }) {
  return (
    <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }}>
      <Text fz="sm" c="dimmed">
        {label}
      </Text>
      <Text fz={tokens.font.size.stat} fw={700} mt={6} c={tone}>
        {value}
      </Text>
    </Paper>
  );
}

function StructureView({ s, reload, editable }: { s: Structure; reload: () => void; editable: boolean }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const [section, setSection] = useState<string | null>(null);
  const [message, setMessage] = useState<string>();
  const [error, setError] = useState<unknown>();
  const year = s.year!;

  const run = async (call: () => Promise<unknown>) => {
    setError(undefined);
    setMessage(undefined);
    try {
      await call();
      reload();
    } catch (e) {
      setError(e);
    }
  };
  const autoPlace = () =>
    run(async () => {
      const r = await unwrap(staffApi.sis.POST('/placements/auto', { body: { grade_id: null } }));
      setMessage(t('academic.autoPlaced', { placed: String(r.placed), remaining: String(r.remaining) }));
    });
  const nextStatus = year.status === 'planned' ? 'open' : year.status === 'open' ? 'closed' : null;

  return (
    <>
      <PageHeader
        title={t('academic.title')}
        subtitle={
          <>
            {t('academic.year', { code: isolate(year.code) })} · {formatDate(year.starts_on, locale)} – {formatDate(year.ends_on, locale)}{' '}
            <Badge variant="light" color={year.status === 'open' ? 'teal' : 'gray'} ms={6}>
              {t(`academic.yearStatus.${year.status}`)}
            </Badge>
          </>
        }
        actions={
          editable && (
            <>
              <Button variant="default" onClick={() => run(() => unwrap(staffApi.sis.POST('/academic/structure/template', { body: { stages: null } })))}>
                {t('academic.template')}
              </Button>
              {nextStatus && (
                <Button variant={nextStatus === 'closed' ? 'subtle' : 'filled'} color={nextStatus === 'closed' ? 'gray' : undefined}
                  onClick={() => run(() => unwrap(staffApi.sis.POST('/academic/years/{yearId}/status', { params: { path: { yearId: year.id } }, body: { status: nextStatus } })))}>
                  {t(nextStatus === 'open' ? 'academic.open' : 'academic.close')}
                </Button>
              )}
            </>
          )
        }
      />
      <ErrorAlert error={error} />
      {message && (
        <Alert variant="light" color="teal" withCloseButton onClose={() => setMessage(undefined)}>
          {message}
        </Alert>
      )}
      <SimpleGrid cols={{ base: 1, sm: 3 }}>
        <Stat label={t('academic.stats.enrolled')} value={s.enrolled} />
        <Stat label={t('academic.stats.capacity')} value={s.capacity} />
        <Paper withBorder radius="lg" p="lg" style={{ borderColor: tokens.color.border }}>
          <Text fz="sm" c="dimmed">
            {t('academic.stats.unplaced')}
          </Text>
          <Group justify="space-between" mt={6}>
            <Text fz={tokens.font.size.stat} fw={700} c={s.unplaced ? tokens.color.warning : undefined}>
              {s.unplaced}
            </Text>
            {editable && s.unplaced > 0 && (
              <Button size="xs" variant="light" onClick={autoPlace}>
                {t('academic.autoPlace')}
              </Button>
            )}
          </Group>
        </Paper>
      </SimpleGrid>

      {s.stages.length === 0 && (
        <Card p="lg">
          <Text c="dimmed">{t('academic.templateHint')}</Text>
        </Card>
      )}
      {s.stages.map((stage) => (
        <Card key={stage.id}>
          <CardTitle>{localized(stage.name, locale)}</CardTitle>
          <Table.ScrollContainer minWidth={640}>
            <Table verticalSpacing="sm" horizontalSpacing="md">
              <Table.Tbody>
                {stage.grades.map((g) => (
                  <Table.Tr key={g.id}>
                    <Table.Td w={200} style={{ verticalAlign: 'top' }}>
                      <Text fw={600}>{localized(g.name, locale)}</Text>
                      <Text fz="sm" c="dimmed">
                        {t('academic.enrolled', { enrolled: String(g.enrolled), capacity: String(g.capacity) })}
                      </Text>
                    </Table.Td>
                    <Table.Td>
                      <Group gap="sm" wrap="wrap">
                        {g.sections.length === 0 && (
                          <Text c="dimmed" fz="sm">
                            {t('academic.noSections')}
                          </Text>
                        )}
                        {g.sections.map((sec) => {
                          const full = sec.capacity != null && sec.enrolled >= sec.capacity;
                          return (
                            <UnstyledButton
                              key={sec.id}
                              onClick={() => setSection(sec.id)}
                              px="sm"
                              py={6}
                              style={{ border: `1px solid ${full ? tokens.color.warningBorder : tokens.color.border}`, borderRadius: tokens.radius.sm, background: full ? tokens.color.warningSoft : undefined }}
                              data-testid={`section-${g.code}-${sec.code}`}
                            >
                              <Text fw={600} fz="sm">
                                <Ltr>{sec.code}</Ltr> · {t(`sectionGender.${sec.gender ?? 'mixed'}`)} · {t('academic.enrolled', { enrolled: String(sec.enrolled), capacity: String(sec.capacity ?? '∞') })}
                              </Text>
                              <Text fz="xs" c="dimmed">
                                {sec.homeroom ? localized(sec.homeroom.name, locale) : t('academic.noHomeroom')}
                              </Text>
                            </UnstyledButton>
                          );
                        })}
                        {editable && <AddSection grade={g} yearId={year.id} onDone={reload} />}
                      </Group>
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        </Card>
      ))}
      <SectionDrawer sectionId={section} onClose={() => setSection(null)} onSaved={reload} editable={editable} />
    </>
  );
}

export function AcademicPage() {
  const { t } = useTranslation();
  const me = useMe();
  const editable = can(me, 'sis.students', 'sis.academic.manage');
  const structure = useLoad(() => unwrap(staffApi.sis.GET('/academic/structure', {})), []);
  return (
    <LoadState loaded={structure}>
      {(s) =>
        s.year ? (
          <StructureView s={s} reload={structure.reload} editable={editable} />
        ) : (
          <>
            <PageHeader title={t('academic.title')} />
            {editable ? <CreateYear onDone={structure.reload} /> : <Text c="dimmed">{t('academic.noYear')}</Text>}
          </>
        )
      }
    </LoadState>
  );
}
