import { Alert, Anchor, Button, Checkbox, Group, NumberInput, Select, SimpleGrid, Stack, Switch, Table, Text, Textarea, TextInput } from '@mantine/core';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../../components/common';
import { useLocale } from '../../../components/locale';
import { localized } from '../../../i18n';
import { tokens } from '../../../theme/tokens';
import { Card, CardTitle, isolate, PageHeader } from '../ui';

type Setup = SisModel<'AdmissionSetup'>;
type Seats = SisModel<'GradeSeats'>;
type DocumentRow = SisModel<'DocumentSetup'> & { key: string };
const below = { inputWrapperOrder: ['label', 'input', 'description', 'error'] as ('label' | 'input' | 'description' | 'error')[] };
const genders = ['boys', 'girls', 'mixed'] as const;

/** صفحة التقديم كما يراها أولياء الأمور: عنوانها وفترتها ومقاعدها وما يُطلب من المتقدم. */
export function AdmissionSetupPage() {
  const [year, setYear] = useState<string>();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/admission-setup', { params: { query: { academicYearId: year } } })), [year]);
  return <LoadState loaded={loaded}>{(data) => <Form key={data.academic_year_id} fetched={data} onYear={setYear} />}</LoadState>;
}

function Form({ fetched, onYear }: { fetched: Setup; onYear: (id: string) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const rows = (d: Setup): DocumentRow[] => d.documents.map((x) => ({ ...x, key: x.id ?? crypto.randomUUID() }));
  const [data, setData] = useState(fetched);
  const [slug, setSlug] = useState(fetched.slug ?? '');
  const [opens, setOpens] = useState(fetched.opens_on ?? '');
  const [closes, setCloses] = useState(fetched.closes_on ?? '');
  const [retention, setRetention] = useState<number | string>(fetched.retention_days);
  const [confirmDays, setConfirmDays] = useState<number | string>(fetched.confirm_days);
  const [intro, setIntro] = useState({ ar: fetched.intro.ar ?? '', en: fetched.intro.en ?? '' });
  const [grades, setGrades] = useState(fetched.grades);
  const [documents, setDocuments] = useState(() => rows(fetched));
  const [busy, setBusy] = useState(false);
  const [saved, setSaved] = useState(false);
  const [error, setError] = useState<unknown>();

  const touch = <T,>(set: (v: T) => void) => (v: T) => {
    setSaved(false);
    set(v);
  };
  const setGrade = (row: Seats, patch: Partial<Seats>) => touch(setGrades)(grades.map((g) => (g === row ? { ...g, ...patch } : g)));
  const setDocument = (key: string, patch: Partial<DocumentRow>) => touch(setDocuments)(documents.map((d) => (d.key === key ? { ...d, ...patch } : d)));
  const year = data.years.find((y) => y.id === data.academic_year_id);
  const gradeNames = [...new Map(data.grades.map((g) => [String(g.grade_order), localized(g.grade, locale)]))].map(([value, label]) => ({ value, label }));
  const campusName = (id?: string | null) => localized(data.campuses.find((c) => c.id === id)?.name, locale);
  const fields = error instanceof ApiError ? error.fields : {};
  const clash = (g: Seats) => g.mixed != null && (g.boys != null || g.girls != null);
  const slugOk = /^[a-z0-9][a-z0-9-]{1,38}[a-z0-9]$/.test(slug);
  const datesOk = opens === '' ? closes === '' : closes >= opens && closes !== '';
  const documentsOk = documents.every((d) => d.name?.ar?.trim() && d.from_order <= d.to_order);
  const daysOk = typeof retention === 'number' && retention >= 30 && retention <= 365 && typeof confirmDays === 'number' && confirmDays >= 2 && confirmDays <= 60;
  const ok = slugOk && datesOk && documentsOk && daysOk && !grades.some(clash) && !!year;

  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const next = await unwrap(
        staffApi.sis.PUT('/admission-setup', {
          body: {
            slug, intro: { ar: intro.ar.trim() || null, en: intro.en.trim() || null }, retention_days: Number(retention), confirm_days: Number(confirmDays), academic_year_id: data.academic_year_id!,
            opens_on: opens || null, closes_on: closes || null, grades,
            documents: documents.map((d) => ({ id: d.id, name: { ar: d.name?.ar?.trim() || null, en: d.name?.en?.trim() || null }, from_order: d.from_order, to_order: d.to_order, is_required: d.is_required })),
          },
        }),
      );
      setData(next);
      setGrades(next.grades);
      setDocuments(rows(next));
      setSaved(true);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  // المقاعد للمدرسة كلها أو لكل فرع. تتبدل صفوف المقاعد وحدها، ويبقى ما كُتب في غيرها
  const split = async (byCampus: boolean) => {
    setBusy(true);
    setError(undefined);
    try {
      const next = await unwrap(staffApi.sis.GET('/admission-setup', { params: { query: { academicYearId: data.academic_year_id!, byCampus } } }));
      setData(next);
      touch(setGrades)(next.grades);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  const suggested = (g: Seats) => (g.suggested_mixed != null ? { boys: null, girls: null, mixed: g.suggested_mixed } : g.suggested_boys != null || g.suggested_girls != null ? { boys: g.suggested_boys, girls: g.suggested_girls, mixed: null } : null);
  const url = `${data.page_base.replace(/\/$/, '')}/${data.slug}`;

  return (
    <>
      <div>
        <Anchor component={Link} to="/admissions" fz="sm">
          {t('adm.title')}
        </Anchor>
        <PageHeader
          title={t('adm.set.title')}
          subtitle={t('adm.set.subtitle')}
          actions={
            <>
              {saved && (
                <Text c="teal.8" role="status">
                  {t('action.saved')}
                </Text>
              )}
              {data.slug && (
                <Button component="a" href={url} target="_blank" rel="noopener" variant="default">
                  {t('adm.set.preview')}
                </Button>
              )}
              <Button onClick={() => void save()} loading={busy} disabled={!ok}>
                {t('action.save')}
              </Button>
            </>
          }
        />
      </div>
      {!year && <Alert color="yellow">{t('error.no_open_year')}</Alert>}
      {!!error && <ErrorAlert error={error} />}
      <Card>
        <CardTitle actions={data.years.length > 1 && <Select aria-label={t('apply.year')} data={data.years.map((y) => ({ value: y.id, label: y.code }))} value={data.academic_year_id} allowDeselect={false} onChange={(v) => v && onYear(v)} w={140} dir="ltr" />}>
          {t('adm.set.page')}
        </CardTitle>
        <Stack p="lg">
          <SimpleGrid cols={{ base: 1, sm: 2, lg: 5 }} style={{ alignItems: 'start' }}>
            <TextInput {...below} label={t('adm.set.slug')} description={t('adm.set.slugHint')} dir="ltr" value={slug} onChange={(e) => touch(setSlug)(e.currentTarget.value.toLowerCase())} maxLength={40} error={(slug !== '' && !slugOk) || !!fields.slug || (error instanceof ApiError && error.code === 'slug_taken')} required />
            <TextInput type="date" label={t('adm.set.opens')} value={opens} onChange={(e) => touch(setOpens)(e.currentTarget.value)} max={year?.ends_on} />
            <TextInput type="date" label={t('adm.set.closes')} value={closes} onChange={(e) => touch(setCloses)(e.currentTarget.value)} max={year?.ends_on} error={!datesOk || !!fields.closes_on} />
            <NumberInput {...below} label={t('adm.set.confirm')} description={t('adm.set.confirmHint')} value={confirmDays} onChange={touch(setConfirmDays)} min={2} max={60} allowDecimal={false} />
            <NumberInput {...below} label={t('adm.set.retention')} description={t('adm.set.retentionHint')} value={retention} onChange={touch(setRetention)} min={30} max={365} allowDecimal={false} />
          </SimpleGrid>
          {data.slug && slug !== data.slug && (
            <Alert color="yellow" variant="light">
              {t('adm.set.slugChange')}
            </Alert>
          )}
          <SimpleGrid cols={{ base: 1, md: 2 }}>
            <Textarea label={t('adm.set.introAr')} dir="rtl" value={intro.ar} onChange={(e) => touch(setIntro)({ ...intro, ar: e.currentTarget.value })} maxLength={600} autosize minRows={2} />
            <Textarea label={t('adm.set.introEn')} dir="ltr" value={intro.en} onChange={(e) => touch(setIntro)({ ...intro, en: e.currentTarget.value })} maxLength={600} autosize minRows={2} />
          </SimpleGrid>
        </Stack>
      </Card>

      <Card>
        <CardTitle
          actions={
            grades.some(suggested) && (
              <Button variant="default" onClick={() => touch(setGrades)(grades.map((g) => ({ ...g, ...suggested(g) })))}>
                {t('adm.set.useSuggested')}
              </Button>
            )
          }
        >
          {t('adm.set.seats', { year: isolate(year?.code ?? '') })}
        </CardTitle>
        <Text c="dimmed" px="lg" pt="md">
          {t('adm.set.seatsHint')}
        </Text>
        {data.campuses.length > 1 && <Switch px="lg" pt="sm" label={t('adm.set.byCampus')} description={t('adm.set.byCampusHint')} checked={data.by_campus} disabled={busy || !year} onChange={(e) => void split(e.currentTarget.checked)} />}
        {grades.some(clash) && (
          <Text c={tokens.color.danger} px="lg" role="alert">
            {t('adm.set.invalid')}
          </Text>
        )}
        <Table.ScrollContainer minWidth={760}>
          <Table verticalSpacing="xs" horizontalSpacing="lg" data-testid="seat-setup">
            <Table.Thead>
              <Table.Tr>
                <Table.Th>{t('staff.students.grade')}</Table.Th>
                {genders.map((x) => (
                  <Table.Th key={x}>{t(`gender.${x}`)}</Table.Th>
                ))}
                <Table.Th>{t('adm.set.meeting')}</Table.Th>
                <Table.Th>{t('adm.set.suggested')}</Table.Th>
              </Table.Tr>
            </Table.Thead>
            <Table.Tbody>
              {grades.map((g) => {
                const name = data.by_campus ? `${localized(g.grade, locale)} · ${campusName(g.campus_id)}` : localized(g.grade, locale);
                const s = suggested(g);
                return (
                  <Table.Tr key={`${g.grade_id}-${g.campus_id ?? ''}`}>
                    <Table.Td fw={600}>{name}</Table.Td>
                    {genders.map((x) => (
                      <Table.Td key={x}>
                        <NumberInput aria-label={t('adm.set.seatsOf', { gender: t(`gender.${x}`), grade: name })} value={g[x] ?? ''} onChange={(v) => setGrade(g, { [x]: typeof v === 'number' ? v : null })} min={0} max={2000} allowDecimal={false} hideControls w={80} error={clash(g)} />
                      </Table.Td>
                    ))}
                    <Table.Td>
                      <Checkbox aria-label={t('adm.set.meetingOf', { grade: name })} checked={g.needs_meeting} onChange={(e) => setGrade(g, { needs_meeting: e.currentTarget.checked })} />
                    </Table.Td>
                    <Table.Td c="dimmed">{s ? genders.filter((x) => s[x] != null).map((x) => `${t(`gender.${x}`)} ${s[x]}`).join(' · ') : '—'}</Table.Td>
                  </Table.Tr>
                );
              })}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      </Card>

      <Card>
        <CardTitle
          actions={
            documents.length < 12 && (
              <Button variant="default" onClick={() => touch(setDocuments)([...documents, { key: crypto.randomUUID(), id: null, name: { ar: '', en: '' }, from_order: data.grades[0]?.grade_order ?? 0, to_order: data.grades.at(-1)?.grade_order ?? 12, is_required: true }])}>
                {t('adm.set.addDoc')}
              </Button>
            )
          }
        >
          {t('adm.set.docs')}
        </CardTitle>
        <Stack p="lg" data-testid="document-setup">
          {documents.length === 0 && <Text c="dimmed">{t('adm.set.docsNone')}</Text>}
          {documents.map((d) => (
            <Group key={d.key} align="flex-end" gap="sm" pb="md" style={{ borderBottom: `1px solid ${tokens.color.divider}` }}>
              <TextInput label={t('adm.set.docAr')} dir="rtl" value={d.name?.ar ?? ''} onChange={(e) => setDocument(d.key, { name: { ar: e.currentTarget.value, en: d.name?.en ?? null } })} maxLength={80} flex="1 1 200px" required />
              <TextInput label={t('adm.set.docEn')} dir="ltr" value={d.name?.en ?? ''} onChange={(e) => setDocument(d.key, { name: { ar: d.name?.ar ?? null, en: e.currentTarget.value } })} maxLength={80} flex="1 1 200px" />
              <Select label={t('adm.set.from')} data={gradeNames} value={nearest(gradeNames, d.from_order)} onChange={(v) => v && setDocument(d.key, { from_order: Number(v) })} allowDeselect={false} w={170} />
              <Select label={t('adm.set.to')} data={gradeNames} value={nearest(gradeNames, d.to_order, true)} onChange={(v) => v && setDocument(d.key, { to_order: Number(v) })} allowDeselect={false} w={170} error={d.from_order > d.to_order} />
              <Checkbox label={t('adm.set.mustHave')} checked={d.is_required} onChange={(e) => setDocument(d.key, { is_required: e.currentTarget.checked })} mb={12} />
              <Button variant="subtle" color="red" onClick={() => touch(setDocuments)(documents.filter((x) => x.key !== d.key))} aria-label={`${t('action.remove')} ${d.name?.ar ?? ''}`}>
                {t('action.remove')}
              </Button>
            </Group>
          ))}
        </Stack>
      </Card>
    </>
  );
}

/** المدى المقترح أوسع من صفوف المدرسة: يظهر أول صف لها فيه أو آخره. */
function nearest(grades: { value: string }[], order: number, last = false): string | null {
  const orders = grades.map((g) => Number(g.value));
  const found = last ? orders.filter((o) => o <= order).at(-1) : orders.find((o) => o >= order);
  return found === undefined ? null : String(found);
}
