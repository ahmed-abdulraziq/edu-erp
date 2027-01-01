import { Alert, Anchor, Badge, Button, FileButton, Group, Loader, NumberInput, Paper, Select, SimpleGrid, Stack, Stepper, Table, Tabs, Text } from '@mantine/core';
import { useState, type DragEvent, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams } from 'react-router';
import { ApiError, staffApi, unwrap, type SisModel } from '../../api/client';
import { ErrorAlert, LoadState, useLoad } from '../../components/common';
import { saveFile } from '../../components/download';
import { useLocale } from '../../components/locale';
import { localized } from '../../i18n';
import { tokens } from '../../theme/tokens';
import { timeOf } from './money';
import { can, useMe } from './StaffShell';
import { Card, CardTitle, formatDate, isolate, PageHeader } from './ui';

type StudentImport = SisModel<'StudentImport'>;

export const maxBytes = 5 * 1024 * 1024;
export const xlsx = '.xlsx,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/** اسم الملف باتجاه أول حرف فيه: الاسم العربي يبقى امتداده في آخره. */
const fileName = (name: string) => `\u2068${name}\u2069`;

/** يرفع الملف ويفتح مراجعته. الحد يُفحص هنا أولًا: ملف كبير يُرفض قبل إرساله. */
function useUpload() {
  const navigate = useNavigate();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const upload = async (file: File | null) => {
    if (!file) return;
    setError(undefined);
    if (file.size > maxBytes) return setError(new ApiError(409, 'import_file_too_large'));
    setBusy(true);
    try {
      const form = new FormData();
      form.append('file', file);
      // النوع المولَّد للملف نص (binary)؛ ما يُرسل فعلًا هو النموذج
      const created = await unwrap(staffApi.sis.POST('/imports/students', { body: { file: file.name }, bodySerializer: () => form }));
      navigate(`/students/import/${created.id}`);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };
  return { upload, busy, error };
}

function Steps({ active }: { active: number }) {
  const { t } = useTranslation();
  return (
    <Stepper active={active} size="sm" allowNextStepsSelect={false}>
      <Stepper.Step label={t('import.step.upload')} />
      <Stepper.Step label={t('import.step.mapping')} />
      <Stepper.Step label={t('import.step.check')} />
      <Stepper.Step label={t('import.step.import')} />
    </Stepper>
  );
}

/** رأس صفحتي الاستيراد وتبويباه: الطلاب، والأرصدة الافتتاحية. كل تبويب لمن يملك صلاحيته. */
export function ImportHeader({ subtitle, actions, active = 'students' }: { subtitle: ReactNode; actions?: ReactNode; active?: 'students' | 'balances' }) {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const me = useMe();
  const both = can(me, 'sis.students', 'sis.student.write') && can(me, 'sis.fees', 'sis.fees.issue');
  return (
    <div>
      <Anchor component={Link} to="/students" fz="sm">
        {t('staff.students.title')}
      </Anchor>
      <PageHeader title={t('import.title')} subtitle={subtitle} actions={actions} />
      {both && (
        <Tabs value={active} onChange={(v) => navigate(v === 'balances' ? '/students/import/balances' : '/students/import')} mt="md">
          <Tabs.List>
            <Tabs.Tab value="students">{t('import.tab.students')}</Tabs.Tab>
            <Tabs.Tab value="balances">{t('import.tab.balances')}</Tabs.Tab>
          </Tabs.List>
        </Tabs>
      )}
    </div>
  );
}

/** الخطوة الأولى: القالب، والرفع بالسحب أو الاختيار، وآخر الملفات. */
export function ImportStartPage() {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { upload, busy, error } = useUpload();
  const [over, setOver] = useState(false);
  const [failed, setFailed] = useState<unknown>();
  const recent = useLoad(() => unwrap(staffApi.sis.GET('/imports/students')), []);

  const template = async () => {
    setFailed(undefined);
    try {
      const file = await unwrap(staffApi.sis.GET('/imports/students/template', { params: { query: { locale } }, parseAs: 'blob' }));
      saveFile(file, `${t('import.templateFile')}.xlsx`);
    } catch (e) {
      setFailed(e);
    }
  };
  const drop = (e: DragEvent) => {
    e.preventDefault();
    setOver(false);
    if (!busy) void upload(e.dataTransfer.files[0] ?? null);
  };

  return (
    <>
      <ImportHeader
        subtitle={t('import.subtitle')}
        actions={
          <Button variant="default" onClick={template}>
            {t('import.template')}
          </Button>
        }
      />
      <Steps active={0} />
      <ErrorAlert error={error ?? failed} />
      <Paper
        radius="lg"
        p={48}
        onDragOver={(e) => {
          e.preventDefault();
          setOver(true);
        }}
        onDragLeave={() => setOver(false)}
        onDrop={drop}
        style={{ border: `2px dashed ${over ? tokens.color.primary : tokens.color.borderStrong}`, background: over ? tokens.color.primarySoft : tokens.color.surface }}
      >
        <Stack align="center" gap="sm">
          {busy ? (
            <>
              <Loader size="sm" />
              <Text role="status">{t('import.checking')}</Text>
            </>
          ) : (
            <>
              <Text fw={600} fz={tokens.font.size.h3}>
                {t('import.dropTitle')}
              </Text>
              <Text c="dimmed" ta="center" maw={560}>
                {t('import.dropHint')}
              </Text>
              <FileButton onChange={(f) => void upload(f)} accept={xlsx} inputProps={{ 'aria-label': t('import.choose') }}>
                {(props) => (
                  <Button mt="sm" {...props}>
                    {t('import.choose')}
                  </Button>
                )}
              </FileButton>
              <Text c="dimmed" fz="sm">
                {t('import.templateHint')}
              </Text>
            </>
          )}
        </Stack>
      </Paper>
      {recent.data && recent.data.length > 0 && (
        <Card>
          <CardTitle>{t('import.recent')}</CardTitle>
          <Table verticalSpacing="sm" horizontalSpacing="lg">
            <Table.Tbody>
              {recent.data.map((i) => (
                <Table.Tr key={i.id}>
                  <Table.Td fw={600}>{fileName(i.file_name)}</Table.Td>
                  <Table.Td c="dimmed">
                    {formatDate(i.created_at, locale)} · {isolate(timeOf(i.created_at))}
                  </Table.Td>
                  <Table.Td>
                    <Badge variant="light" color={i.status === 'completed' ? 'teal' : 'gray'}>
                      {t(`import.status.${i.status}`)}
                    </Badge>
                  </Table.Td>
                  <Table.Td>{i.status === 'completed' ? i.imported : i.total}</Table.Td>
                  <Table.Td style={{ textAlign: 'end' }}>
                    <Anchor component={Link} to={`/students/import/${i.id}`} fz="sm">
                      {t('import.open')}
                    </Anchor>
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

function CountCard({ label, value, note, color, background }: { label: string; value: number; note: string; color: string; background: string }) {
  return (
    <Paper radius="lg" p="lg" style={{ background }} role="group" aria-label={label}>
      <Text fw={600} c={color}>
        {label}
      </Text>
      <Text fz={tokens.font.size.stat} fw={700} c={color} mt={4}>
        {value}
      </Text>
      <Text fz="sm" c={color}>
        {note}
      </Text>
    </Paper>
  );
}

/** عمود الملف لكل حقل عندنا. ما لا نعرفه من أعمدة الملف لا يُستورد ويُذكر. */
function Mapping({ data, onDone }: { data: StudentImport; onDone: (i: StudentImport) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const missing = data.missing_fields.length > 0;
  const [editing, setEditing] = useState(missing);
  const [draft, setDraft] = useState<Record<string, number | null>>(() => Object.fromEntries(data.mapping.map((m) => [m.field, m.column ?? null])));
  const [error, setError] = useState<unknown>();
  const [busy, setBusy] = useState(false);
  const used = new Set((editing ? Object.values(draft) : data.mapping.map((m) => m.column)).filter((c) => c != null));
  const ignored = data.columns.filter((c, i) => c && !used.has(i));

  const save = async () => {
    setBusy(true);
    setError(undefined);
    try {
      const mapping = Object.entries(draft).map(([field, column]) => ({ field, column }));
      onDone(await unwrap(staffApi.sis.PUT('/imports/students/{importId}/mapping', { params: { path: { importId: data.id } }, body: { mapping } })));
      setEditing(false);
    } catch (e) {
      setError(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Card>
      <CardTitle
        actions={
          !editing &&
          data.status === 'checked' && (
            <Button variant="light" size="xs" onClick={() => setEditing(true)}>
              {t('import.mappingEdit')}
            </Button>
          )
        }
      >
        {t('import.mapping')}
      </CardTitle>
      <Stack p="lg" gap="sm">
        {missing && (
          <Alert color="yellow" variant="light">
            {t('import.mappingMissing', { fields: data.mapping.filter((m) => data.missing_fields.includes(m.field)).map((m) => localized(m.label, locale)).join('، ') })}
          </Alert>
        )}
        {editing
          ? data.mapping.map((m) => (
              <Select
                key={m.field}
                size="sm"
                label={localized(m.label, locale)}
                withAsterisk={m.required}
                placeholder={t('import.noColumn')}
                clearable
                data={data.columns.map((c, i) => ({ value: String(i), label: c || `#${i + 1}`, disabled: draft[m.field] !== i && used.has(i) }))}
                value={draft[m.field] == null ? null : String(draft[m.field])}
                onChange={(v) => setDraft({ ...draft, [m.field]: v == null ? null : Number(v) })}
              />
            ))
          : data.mapping
              .filter((m) => m.column != null)
              .map((m) => (
                <Group key={m.field} justify="space-between" wrap="nowrap" gap="sm">
                  <Text fz="sm" c="dimmed">
                    {data.columns[m.column!]}
                  </Text>
                  <Text fz="sm" fw={500} ta="end">
                    {localized(m.label, locale)}
                  </Text>
                </Group>
              ))}
        {ignored.length > 0 && (
          <Text fz="sm" c="dimmed">
            {t('import.ignored', { columns: ignored.join('، ') })}
          </Text>
        )}
        <ErrorAlert error={error} />
        {editing && (
          <Group>
            <Button size="sm" onClick={save} loading={busy} disabled={data.mapping.some((m) => m.required && draft[m.field] == null)}>
              {t('import.mappingSave')}
            </Button>
            {!missing && (
              <Button size="sm" variant="subtle" color="gray" onClick={() => setEditing(false)}>
                {t('action.cancel')}
              </Button>
            )}
          </Group>
        )}
      </Stack>
    </Card>
  );
}

/** الشعب التي في الملف وليست في المدرسة: تُراجع بأعداد طلابها، ثم تُنشأ كلها ويُعاد الفحص. */
function MissingSections({ data, onDone }: { data: StudentImport; onDone: (i: StudentImport) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const me = useMe();
  const largest = Math.max(...data.missing_sections.map((s) => s.students));
  const [capacity, setCapacity] = useState<number | string>(Math.min(200, Math.max(30, largest)));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const count = String(data.missing_sections.length);
  const create = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onDone(await unwrap(staffApi.sis.POST('/imports/students/{importId}/sections', { params: { path: { importId: data.id } }, body: { capacity: Number(capacity) || null } })));
    } catch (e) {
      setError(e);
      setBusy(false);
    }
  };
  return (
    <Card>
      <CardTitle>{t('import.sections.title', { count })}</CardTitle>
      <Stack p="lg" gap="md">
        <Text c="dimmed" fz="sm">
          {t('import.sections.text')}
        </Text>
        <SimpleGrid cols={{ base: 1, sm: 2, lg: 3 }} spacing="lg" verticalSpacing="sm">
          {[...new Set(data.missing_sections.map((s) => s.grade_id))].map((grade) => ({ grade, sections: data.missing_sections.filter((s) => s.grade_id === grade) })).map(({ grade, sections }) => (
            <div key={grade}>
              <Text fw={600} fz="sm" mb={4}>
                {localized(sections[0]!.grade, locale)}
              </Text>
              <Group gap={6}>
                {sections.map((s) => (
                  <Badge key={s.code} variant="light" tt="none" color={s.students <= 2 ? 'yellow' : 'gray'}>
                    {isolate(s.code)} · {s.students}
                    {s.gender === 'mixed' && ` · ${t('sectionGender.mixed')}`}
                  </Badge>
                ))}
              </Group>
            </div>
          ))}
        </SimpleGrid>
        <ErrorAlert error={error} />
        {can(me, 'sis.students', 'sis.academic.manage') ? (
          <Group align="flex-end">
            <NumberInput label={t('import.sections.capacity')} value={capacity} onChange={setCapacity} min={largest} max={200} allowDecimal={false} w={160} />
            <Button onClick={create} loading={busy}>
              {t('import.sections.create', { count })}
            </Button>
          </Group>
        ) : (
          <Text fz="sm">{t('import.sections.noPermission')}</Text>
        )}
      </Stack>
    </Card>
  );
}

function Review({ data, onChange }: { data: StudentImport; onChange: (i: StudentImport) => void }) {
  const { t } = useTranslation();
  const { locale } = useLocale();
  const { upload, busy: uploading, error: uploadError } = useUpload();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const importable = data.ready + data.warnings;
  const issueCount = data.error_issues + data.warning_issues;
  const mapped = data.missing_fields.length === 0;

  const commit = async () => {
    setBusy(true);
    setError(undefined);
    try {
      onChange(await unwrap(staffApi.sis.POST('/imports/students/{importId}/commit', { params: { path: { importId: data.id } } })));
    } catch (e) {
      setError(e);
      // التحقق أُعيد قبل الاستيراد: ما استجد من أخطاء يظهر في القائمة
      if (e instanceof ApiError && e.code === 'import_has_errors') onChange(await unwrap(staffApi.sis.GET('/imports/students/{importId}', { params: { path: { importId: data.id } } })));
    } finally {
      setBusy(false);
    }
  };
  const report = async () => {
    setError(undefined);
    try {
      const file = await unwrap(staffApi.sis.GET('/imports/students/{importId}/report', { params: { path: { importId: data.id }, query: { locale } }, parseAs: 'blob' }));
      saveFile(file, `${data.file_name.replace(/\.xlsx$/i, '')}-${t('import.reportFile')}.xlsx`);
    } catch (e) {
      setError(e);
    }
  };

  if (data.status === 'completed') {
    return (
      <Card>
        <Stack p="xl" gap="sm">
          <Text fz={tokens.font.size.h2} fw={700} component="h2" m={0} c={tokens.color.success}>
            {t('import.doneTitle', { count: String(importable) })}
          </Text>
          <Text c="dimmed">{t('import.doneText', { year: isolate(data.year_code) })}</Text>
          {data.skipped > 0 && <Text c="dimmed">{t('import.skipped', { count: String(data.skipped) })}</Text>}
          <Group mt="sm">
            <Button component={Link} to="/students">
              {t('import.toStudents')}
            </Button>
            <Button component={Link} to="/students/import" variant="default">
              {t('import.another')}
            </Button>
          </Group>
        </Stack>
      </Card>
    );
  }

  return (
    <>
      {mapped && (
        <SimpleGrid cols={{ base: 1, sm: 3 }}>
          <CountCard label={t('import.count.ready')} value={data.ready} note={t('import.count.readyNote')} color={tokens.color.success} background={tokens.color.successSoft} />
          <CountCard label={t('import.count.warnings')} value={data.warnings} note={t('import.count.warningsNote')} color={tokens.color.warning} background={tokens.color.warningSoft} />
          <CountCard label={t('import.count.errors')} value={data.errors} note={t('import.count.errorsNote')} color={tokens.color.danger} background={tokens.color.dangerSoft} />
        </SimpleGrid>
      )}
      {data.skipped > 0 && <Text c="dimmed">{t('import.skipped', { count: String(data.skipped) })}</Text>}
      {mapped && data.missing_sections.length > 0 && <MissingSections data={data} onDone={onChange} />}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: tokens.space.lg, alignItems: 'flex-start' }}>
        {mapped && (
          <Card style={{ flex: '3 1 560px', borderColor: tokens.color.border, overflow: 'hidden' }}>
            <CardTitle>{t('import.issues')}</CardTitle>
            {data.issues.length === 0 ? (
              <Text p="lg" c="dimmed">
                {t('import.noIssues')}
              </Text>
            ) : (
              <Table.ScrollContainer minWidth={620}>
                <Table verticalSpacing="sm" horizontalSpacing="md">
                  <Table.Thead>
                    <Table.Tr>
                      {['row', 'student', 'kind', 'problem', 'fix'].map((c) => (
                        <Table.Th key={c}>{t(`import.col.${c}`)}</Table.Th>
                      ))}
                    </Table.Tr>
                  </Table.Thead>
                  <Table.Tbody>
                    {data.issues.map((i, n) => (
                      <Table.Tr key={n}>
                        <Table.Td>{i.row}</Table.Td>
                        <Table.Td fw={500}>{i.student ?? '—'}</Table.Td>
                        <Table.Td>
                          <Badge variant="light" tt="none" miw="max-content" color={i.severity === 'error' ? 'red' : 'yellow'}>
                            {t(`import.severity.${i.severity}`)}
                          </Badge>
                        </Table.Td>
                        <Table.Td>{localized(i.message, locale)}</Table.Td>
                        <Table.Td c="dimmed">{localized(i.fix, locale)}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </Table.ScrollContainer>
            )}
            {issueCount > data.issues.length && (
              <Text p="md" fz="sm" c="dimmed">
                {t('import.issuesShown', { shown: String(data.issues.length), total: String(issueCount) })}
              </Text>
            )}
          </Card>
        )}
        <div style={{ flex: '1 1 300px' }}>
          <Mapping key={data.missing_fields.join()} data={data} onDone={onChange} />
        </div>
      </div>
      <ErrorAlert error={error ?? uploadError} />
      {mapped && (
        // ثابت أسفل الشاشة: قائمة الصفوف قد تطول
        <Card p="lg" style={{ borderColor: tokens.color.border, position: 'sticky', bottom: tokens.space.lg, boxShadow: '0 4px 16px rgb(24 33 47 / 10%)' }}>
          <Group justify="space-between" wrap="wrap">
            <Group>
              <Button size="md" onClick={commit} loading={busy} disabled={data.errors > 0 || importable === 0}>
                {t('import.commit', { count: String(importable) })}
              </Button>
              {issueCount > 0 && (
                <Button size="md" variant="default" onClick={report}>
                  {t('import.report', { count: String(issueCount) })}
                </Button>
              )}
              {data.errors > 0 && (
                <FileButton onChange={(f) => void upload(f)} accept={xlsx} inputProps={{ 'aria-label': t('import.uploadAgain') }}>
                  {(props) => (
                    <Button size="md" variant="light" loading={uploading} {...props}>
                      {t('import.uploadAgain')}
                    </Button>
                  )}
                </FileButton>
              )}
            </Group>
            <Text c="dimmed" fz="sm" maw={460} role="status">
              {busy ? t('import.importing') : data.errors > 0 ? t('import.blocked') : importable > 0 ? t('import.ready', { year: isolate(data.year_code) }) : t('error.import_nothing_new')}
            </Text>
          </Group>
        </Card>
      )}
    </>
  );
}

/** المراجعة والاستيراد: الأعداد الثلاثة، والصفوف التي تحتاج انتباهًا، والمطابقة، ثم الاستيراد كاملًا. */
export function ImportReviewPage() {
  const { t } = useTranslation();
  const { importId = '' } = useParams();
  const loaded = useLoad(() => unwrap(staffApi.sis.GET('/imports/students/{importId}', { params: { path: { importId } } })), [importId]);
  const [current, setCurrent] = useState<StudentImport>();
  return (
    <LoadState loaded={loaded}>
      {(fetched) => {
        const data = current?.id === importId ? current : fetched;
        return (
          <>
            <ImportHeader subtitle={t('import.file', { file: fileName(data.file_name), rows: String(data.total), time: isolate(timeOf(data.created_at)) })} />
            <Steps active={data.status === 'completed' ? 4 : data.missing_fields.length > 0 ? 1 : data.errors > 0 ? 2 : 3} />
            <Review data={data} onChange={setCurrent} />
          </>
        );
      }}
    </LoadState>
  );
}
